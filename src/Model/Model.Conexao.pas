unit Model.Conexao;

{ DataModule de conexão com o Firebird.

  Componentes (definidos no .dfm):
  - fdConexao: conexão principal, usada pelas telas (thread principal);
  - fdDriverFB: driver FireDAC do Firebird (biblioteca cliente do .ini);
  - fdCursorEspera: cursor de espera do FireDAC nas consultas das telas.

  Política de transação usada em toda a aplicação:
  - READ COMMITTED + RECORD_VERSION: cada comando enxerga o último dado confirmado;
  - WAIT com lock_timeout: um comando que encontra um registro bloqueado por outra
    transação aguarda o término dela (em vez de falhar imediatamente) e então lê
    o valor mais recente. É isso que serializa as reservas de estoque.

  As importações rodam em threads e cada uma usa a sua própria conexão
  (NovaConexao), com a mesma configuração da principal. }

interface

uses
  System.SysUtils, System.Classes, Data.DB,
  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Error, FireDAC.Stan.Def,
  FireDAC.Stan.Pool, FireDAC.Stan.Async, FireDAC.Stan.Param, FireDAC.Phys.Intf,
  FireDAC.Phys, FireDAC.Phys.FB, FireDAC.Phys.FBDef, FireDAC.Phys.IBBase, FireDAC.DApt,
  FireDAC.UI.Intf, FireDAC.Comp.UI, FireDAC.VCLUI.Wait, FireDAC.Comp.Client,
  FireDAC.Comp.DataSet;

type
  TdmConexao = class(TDataModule)
    fdConexao: TFDConnection;
    fdDriverFB: TFDPhysFBDriverLink;
    fdCursorEspera: TFDGUIxWaitCursor;
    procedure DataModuleCreate(Sender: TObject);
  public
    { Aplica o .ini à conexão principal (desconectada). Chamada na criação e
      depois que o usuário altera as credenciais locais. }
    procedure AplicarConfiguracao;

    { Abre a conexão principal. }
    procedure Conectar;

    { Nova conexão independente, já aberta (o chamador é o dono). Usada em
      threads de importação e nos testes de concorrência. }
    function NovaConexao: TFDConnection;

    function DescricaoBanco: string;
  end;

var
  dmConexao: TdmConexao;

{ Atalho para criação de queries em código (DAOs). }
function NovaQuery(AConexao: TFDConnection; const ASQL: string): TFDQuery;

{ Erros de bloqueio/deadlock que justificam repetir a transação. }
function EhConflitoDeBloqueio(E: Exception): Boolean;
function EhViolacaoDeUnicidade(E: Exception): Boolean;

implementation

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

uses
  Model.Config;

{ TdmConexao }

procedure TdmConexao.DataModuleCreate(Sender: TObject);
begin
  AplicarConfiguracao;
end;

procedure TdmConexao.AplicarConfiguracao;
var
  LCfg: TConfig;
begin
  LCfg := TConfig.Instancia;

  if (LCfg.BancoBibliotecaCliente <> '') and FileExists(LCfg.BancoBibliotecaCliente) then
    fdDriverFB.VendorLib := LCfg.BancoBibliotecaCliente;

  fdConexao.Connected := False;
  fdConexao.Params.Values['Server'] := LCfg.BancoServidor;
  fdConexao.Params.Values['Port'] := LCfg.BancoPorta.ToString;
  fdConexao.Params.Values['Database'] := LCfg.BancoArquivo;
  fdConexao.Params.Values['User_Name'] := LCfg.BancoUsuario;
  fdConexao.Params.Values['Password'] := LCfg.BancoSenha;
  fdConexao.Params.Values['CharacterSet'] := LCfg.BancoCharset;
  fdConexao.TxOptions.Params.Values['lock_timeout'] := LCfg.BancoLockTimeoutSeg.ToString;
end;

procedure TdmConexao.Conectar;
begin
  fdConexao.Connected := True;
end;

function TdmConexao.NovaConexao: TFDConnection;
begin
  Result := TFDConnection.Create(nil);
  try
    Result.LoginPrompt := False;
    Result.Params.Assign(fdConexao.Params);
    Result.TxOptions.Assign(fdConexao.TxOptions);
    Result.TxOptions.Params.Assign(fdConexao.TxOptions.Params);
    Result.UpdateOptions.Assign(fdConexao.UpdateOptions);
    Result.FetchOptions.Assign(fdConexao.FetchOptions);
    Result.ResourceOptions.Assign(fdConexao.ResourceOptions);
    Result.ResourceOptions.SilentMode := True; // sem cursor de espera (uso em threads)
    Result.Connected := True;
  except
    Result.Free;
    raise;
  end;
end;

function TdmConexao.DescricaoBanco: string;
begin
  Result := Format('%s:%s', [TConfig.Instancia.BancoServidor, TConfig.Instancia.BancoArquivo]);
end;

{ Funções auxiliares }

function NovaQuery(AConexao: TFDConnection; const ASQL: string): TFDQuery;
begin
  Result := TFDQuery.Create(nil);
  Result.Connection := AConexao;
  Result.SQL.Text := ASQL;
end;

function EhConflitoDeBloqueio(E: Exception): Boolean;
begin
  Result := (E is EFDDBEngineException) and
    (EFDDBEngineException(E).Kind = ekRecordLocked);
end;

function EhViolacaoDeUnicidade(E: Exception): Boolean;
begin
  Result := (E is EFDDBEngineException) and
    (EFDDBEngineException(E).Kind = ekUKViolated);
end;

end.
