unit Testes.Ambiente;

{ Ambiente dos testes com banco.

  - Usa um banco EXCLUSIVO (tests\bin\SIG2000_TESTES.FDB, definido em
    tests\bin\SIG2000Testes.ini), recriado no início de cada execução com os
    mesmos scripts da pasta sql (01_estrutura.sql e 02_carga_inicial.sql).
    Por segurança, recusa rodar sobre um arquivo chamado SIG2000.FDB.
  - ReiniciarDados volta o banco à carga inicial; as fixtures chamam antes de
    cada caso (ou antes da sequência CA01-CA07).
  - A conexão principal do DataModule faz o papel da "instância A" (tela);
    cada importação usa uma conexão nova, como uma outra instância. }

interface

uses
  System.SysUtils, System.Classes,
  FireDAC.Comp.Client,
  Model.Entidades, Model.Servico.Importacao, Model.Servico.Estoque, Model.Servico.Cliente;

type
  PResultadoImportacao = ^TResultadoImportacao;

  TAmbiente = class
  strict private
    class var FPreparado: Boolean;
    class function PastaSql: string;
    class procedure ExecutarScript(AConexao: TFDConnection; const AArquivo: string);
    class procedure CriarBanco;
  public
    { Cria o DataModule e o banco de testes (uma vez por execução). }
    class procedure Preparar;
    class procedure Encerrar;
    { Apaga pedidos, tentativas, movimentos e cadastros e recarrega 02_carga_inicial.sql. }
    class procedure ReiniciarDados;

    class function Conexao: TFDConnection;
    class function Escalar(const ASQL: string): Integer;
    class procedure Executar(const ASQL: string);
    class procedure Saldo(const AProdutoId: Integer; out AFisica, AReservada: Integer);
    class function Reservado(const AProdutoId: Integer): Integer;
    class procedure DefinirDisponivel(const AProdutoId, ADisponivel: Integer);

    { Importação em conexão própria (outra instância). }
    class function Importar(const ACodPedido: Integer; const AOrigemId: Integer = 0): TResultadoImportacao;
    { Thread de importação ainda não iniciada (FreeOnTerminate = False). }
    class function ThreadImportacao(const ACodPedido: Integer;
      const ADestino: PResultadoImportacao): TThread;
    class function Movimentar(const AProdutoId: Integer; const ATipo: TTipoMovimento;
      const AQuantidade: Integer; const AMotivo: string): TResultadoAjuste;
    class function CadastrarCliente(const ACodPortal: Integer; const ANome: string): TResultadoCadastro;
  end;

implementation

uses
  System.IOUtils, System.Variants,
  FireDAC.Stan.Intf, FireDAC.Comp.Script, FireDAC.Comp.ScriptCommands, FireDAC.Stan.Util,
  Model.Config, Model.Conexao, Model.Portal.Cliente;

{ TAmbiente }

class function TAmbiente.PastaSql: string;
begin
  Result := ExpandFileName(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\sql'));
end;

class procedure TAmbiente.ExecutarScript(AConexao: TFDConnection; const AArquivo: string);
var
  LScript: TFDScript;
begin
  LScript := TFDScript.Create(nil);
  try
    LScript.Connection := AConexao;
    LScript.ScriptOptions.BreakOnError := True;
    LScript.SQLScriptFileName := TPath.Combine(PastaSql, AArquivo);
    // Transação explícita: o COMMIT do script (02_carga_inicial.sql) a confirma.
    AConexao.StartTransaction;
    try
      if not LScript.ExecuteAll or (LScript.TotalErrors > 0) then
        raise Exception.CreateFmt('Falha ao executar %s (%d erro(s)).', [AArquivo, LScript.TotalErrors]);
      if AConexao.InTransaction then
        AConexao.Commit;
    except
      if AConexao.InTransaction then
        AConexao.Rollback;
      raise;
    end;
  finally
    LScript.Free;
  end;
end;

class procedure TAmbiente.CriarBanco;
var
  LArquivo: string;
  LConexao: TFDConnection;
begin
  LArquivo := TConfig.Instancia.BancoArquivo;
  if SameText(ExtractFileName(LArquivo), 'SIG2000.FDB') then
    raise Exception.Create('Os testes não rodam sobre o banco da aplicação (SIG2000.FDB). ' +
      'Ajuste [Banco] Arquivo em ' + TConfig.Instancia.ArquivoIni);

  if FileExists(LArquivo) and not DeleteFile(LArquivo) then
    raise Exception.CreateFmt('Não foi possível apagar o banco de testes anterior: %s', [LArquivo]);

  LConexao := TFDConnection.Create(nil);
  try
    LConexao.LoginPrompt := False;
    LConexao.Params.Assign(dmConexao.fdConexao.Params);
    LConexao.Params.Values['CreateDatabase'] := 'Yes';
    LConexao.Params.Values['PageSize'] := '16384';
    LConexao.ResourceOptions.SilentMode := True;
    LConexao.Connected := True;
    ExecutarScript(LConexao, '01_estrutura.sql');
    ExecutarScript(LConexao, '02_carga_inicial.sql');
  finally
    LConexao.Free;
  end;
end;

class procedure TAmbiente.Preparar;
begin
  if FPreparado then
    Exit;
  // As senhas ficam fora do repositório: o .ini local é criado a partir do exemplo.
  if not FileExists(ChangeFileExt(ParamStr(0), '.ini')) then
    raise Exception.CreateFmt('Configuração ausente. Copie %s.exemplo para %s e informe as senhas.',
      [ExtractFileName(ChangeFileExt(ParamStr(0), '.ini')), ExtractFileName(ChangeFileExt(ParamStr(0), '.ini'))]);
  if TConfig.Instancia.BancoSenha = '' then
    raise Exception.Create('Informe [Banco] Senha em ' + TConfig.Instancia.ArquivoIni);
  dmConexao := TdmConexao.Create(nil);
  dmConexao.fdConexao.ResourceOptions.SilentMode := True; // console: sem cursor de espera
  CriarBanco;
  dmConexao.Conectar;
  TPortalServico.Instancia; // criado na thread principal
  FPreparado := True;
end;

class procedure TAmbiente.Encerrar;
begin
  FreeAndNil(dmConexao);
  FPreparado := False;
end;

class procedure TAmbiente.ReiniciarDados;
begin
  Executar('UPDATE IMPORTACAO_TENTATIVA SET TENTATIVA_ORIGEM_ID = NULL');
  Executar('DELETE FROM IMPORTACAO_TENTATIVA');
  Executar('DELETE FROM PEDIDO_ITEM');
  Executar('DELETE FROM PEDIDO');
  Executar('DELETE FROM MOVIMENTO_ESTOQUE');
  Executar('DELETE FROM ESTOQUE');
  Executar('DELETE FROM PRODUTO');
  Executar('DELETE FROM CLIENTE');
  ExecutarScript(Conexao, '02_carga_inicial.sql');
  TConfig.Instancia.AtrasoAntesCommitMs := 0;
end;

class function TAmbiente.Conexao: TFDConnection;
begin
  Result := dmConexao.fdConexao;
end;

class function TAmbiente.Escalar(const ASQL: string): Integer;
var
  LValor: Variant;
begin
  LValor := Conexao.ExecSQLScalar(ASQL);
  if VarIsNull(LValor) then
    Result := 0
  else
    Result := LValor;
end;

class procedure TAmbiente.Executar(const ASQL: string);
begin
  Conexao.ExecSQL(ASQL);
end;

class procedure TAmbiente.Saldo(const AProdutoId: Integer; out AFisica, AReservada: Integer);
begin
  AFisica := Escalar('SELECT QTD_FISICA FROM ESTOQUE WHERE PRODUTO_ID = ' + AProdutoId.ToString);
  AReservada := Escalar('SELECT QTD_RESERVADA FROM ESTOQUE WHERE PRODUTO_ID = ' + AProdutoId.ToString);
end;

class function TAmbiente.Reservado(const AProdutoId: Integer): Integer;
begin
  Result := Escalar('SELECT QTD_RESERVADA FROM ESTOQUE WHERE PRODUTO_ID = ' + AProdutoId.ToString);
end;

class procedure TAmbiente.DefinirDisponivel(const AProdutoId, ADisponivel: Integer);
begin
  Executar(Format('UPDATE ESTOQUE SET QTD_FISICA = QTD_RESERVADA + %d WHERE PRODUTO_ID = %d',
    [ADisponivel, AProdutoId]));
end;

class function TAmbiente.Importar(const ACodPedido, AOrigemId: Integer): TResultadoImportacao;
var
  LConexao: TFDConnection;
  LServico: TImportacaoServico;
begin
  LConexao := dmConexao.NovaConexao;
  try
    LServico := TImportacaoServico.Create(LConexao, TPortalServico.Instancia);
    try
      Result := LServico.Importar(ACodPedido, AOrigemId);
    finally
      LServico.Free;
    end;
  finally
    LConexao.Free;
  end;
end;

class function TAmbiente.ThreadImportacao(const ACodPedido: Integer;
  const ADestino: PResultadoImportacao): TThread;
begin
  // Os Assert ficam na thread do teste: aqui só se guarda o resultado.
  Result := TThread.CreateAnonymousThread(
    procedure
    begin
      try
        ADestino^ := TAmbiente.Importar(ACodPedido);
      except
        on E: Exception do
          ADestino^.Mensagem := 'Exceção: ' + E.Message;
      end;
    end);
  Result.FreeOnTerminate := False;
end;

class function TAmbiente.Movimentar(const AProdutoId: Integer; const ATipo: TTipoMovimento;
  const AQuantidade: Integer; const AMotivo: string): TResultadoAjuste;
var
  LServico: TEstoqueServico;
begin
  LServico := TEstoqueServico.Create(Conexao);
  try
    Result := LServico.RegistrarMovimento(AProdutoId, ATipo, AQuantidade, AMotivo);
  finally
    LServico.Free;
  end;
end;

class function TAmbiente.CadastrarCliente(const ACodPortal: Integer;
  const ANome: string): TResultadoCadastro;
var
  LServico: TClienteServico;
begin
  LServico := TClienteServico.Create(Conexao);
  try
    Result := LServico.Cadastrar(ACodPortal, ANome);
  finally
    LServico.Free;
  end;
end;

end.
