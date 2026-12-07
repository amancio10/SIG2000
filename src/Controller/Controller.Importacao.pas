unit Controller.Importacao;

{ Intermedia a View e a rotina de importação. A importação (HTTP + banco) roda
  em uma thread com conexão própria, para a interface continuar responsiva;
  o resultado volta para a thread principal via TThread.Queue. }

interface

uses
  System.SysUtils, System.Classes,
  Model.Entidades, Model.Servico.Importacao;

type
  TImportacaoController = class
  private
    FEmExecucao: Boolean;
    procedure Executar(const ACodPedido, AOrigemId: Integer;
      const AoConcluir: TProc<TResultadoImportacao>; const AoFalhar: TProc<string>);
  public
    procedure Importar(const ACodPedido: Integer;
      const AoConcluir: TProc<TResultadoImportacao>; const AoFalhar: TProc<string>);
    procedure TentarNovamente(const ATentativa: TTentativa;
      const AoConcluir: TProc<TResultadoImportacao>; const AoFalhar: TProc<string>);

    function PodeTentarNovamente(const ATentativa: TTentativa): Boolean;
    { Código do portal do cliente ausente, quando a tentativa foi rejeitada por cliente. }
    function ClienteAusente(const ATentativa: TTentativa): Integer;
    function ModoSimulado(const ACodPedido: Integer): Boolean;

    property EmExecucao: Boolean read FEmExecucao;
  end;

implementation

uses
  FireDAC.Comp.Client,
  Model.Conexao, Model.Portal.Cliente;

{ TImportacaoController }

function TImportacaoController.PodeTentarNovamente(const ATentativa: TTentativa): Boolean;
begin
  Result := (ATentativa.Id > 0) and ATentativa.Status.PermiteReprocessar;
end;

function TImportacaoController.ClienteAusente(const ATentativa: TTentativa): Integer;
begin
  if ATentativa.Status = stRejeitadoCadastro then
    Result := ClienteAusenteDaMensagem(ATentativa.Mensagem)
  else
    Result := 0;
end;

function TImportacaoController.ModoSimulado(const ACodPedido: Integer): Boolean;
begin
  Result := TPortalServico.Instancia.PossuiCenarioSimulado(ACodPedido);
end;

procedure TImportacaoController.Importar(const ACodPedido: Integer;
  const AoConcluir: TProc<TResultadoImportacao>; const AoFalhar: TProc<string>);
begin
  if ACodPedido <= 0 then
    raise EArgumentException.Create('Informe um número de pedido inteiro positivo.');
  Executar(ACodPedido, 0, AoConcluir, AoFalhar);
end;

procedure TImportacaoController.TentarNovamente(const ATentativa: TTentativa;
  const AoConcluir: TProc<TResultadoImportacao>; const AoFalhar: TProc<string>);
begin
  if not PodeTentarNovamente(ATentativa) then
    raise EArgumentException.Create(
      'Selecione uma tentativa encerrada com falha ou rejeição para tentar novamente.');
  Executar(ATentativa.CodPedidoPortal, ATentativa.Id, AoConcluir, AoFalhar);
end;

procedure TImportacaoController.Executar(const ACodPedido, AOrigemId: Integer;
  const AoConcluir: TProc<TResultadoImportacao>; const AoFalhar: TProc<string>);
begin
  if FEmExecucao then
    raise EInvalidOpException.Create('Já existe uma importação em andamento.');
  FEmExecucao := True;

  // Garante a criação do serviço de portal na thread principal.
  TPortalServico.Instancia;

  TThread.CreateAnonymousThread(
    procedure
    var
      LConexao: TFDConnection;
      LServico: TImportacaoServico;
      LResultado: TResultadoImportacao;
      LErro: string;
    begin
      LErro := '';
      try
        LConexao := dmConexao.NovaConexao;
        try
          LServico := TImportacaoServico.Create(LConexao, TPortalServico.Instancia);
          try
            LResultado := LServico.Importar(ACodPedido, AOrigemId);
          finally
            LServico.Free;
          end;
        finally
          LConexao.Free;
        end;
      except
        on E: Exception do
          LErro := E.Message;
      end;

      TThread.Queue(nil,
        procedure
        begin
          FEmExecucao := False;
          if LErro = '' then
            AoConcluir(LResultado)
          else
            AoFalhar(LErro);
        end);
    end).Start;
end;

end.
