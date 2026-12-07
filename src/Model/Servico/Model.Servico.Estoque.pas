unit Model.Servico.Estoque;

{ Entradas e saídas de estoque.
  O saldo é relido com bloqueio (SELECT ... WITH LOCK) no momento da gravação,
  portanto uma saída considera o disponível ATUAL, e não o que estava na tela
  quando o usuário abriu o ajuste. O ajuste e o movimento são gravados na mesma
  transação. }

interface

uses
  System.SysUtils,
  FireDAC.Comp.Client,
  Model.Entidades, Model.DAO.Estoque;

type
  TResultadoAjuste = record
    Sucesso: Boolean;
    Mensagem: string;
    Produto: TProdutoEstoque; // saldos após a operação (ou atuais, se recusada)
  end;

  TEstoqueServico = class
  private
    FConexao: TFDConnection;
    FDAO: TEstoqueDAO;
  public
    constructor Create(AConexao: TFDConnection);
    destructor Destroy; override;
    function RegistrarMovimento(const AProdutoId: Integer; const ATipo: TTipoMovimento;
      const AQuantidade: Integer; const AMotivo: string): TResultadoAjuste;
  end;

const
  TAMANHO_MOTIVO = 200;

implementation

uses
  Model.Conexao;

const
  MAX_REPETICOES = 3;

{ TEstoqueServico }

constructor TEstoqueServico.Create(AConexao: TFDConnection);
begin
  inherited Create;
  FConexao := AConexao;
  FDAO := TEstoqueDAO.Create(AConexao);
end;

destructor TEstoqueServico.Destroy;
begin
  FDAO.Free;
  inherited;
end;

function TEstoqueServico.RegistrarMovimento(const AProdutoId: Integer;
  const ATipo: TTipoMovimento; const AQuantidade: Integer;
  const AMotivo: string): TResultadoAjuste;
var
  LMotivo: string;
  LFisica, LReservada, LPosterior, LRepeticao: Integer;
  LMov: TMovimento;
begin
  Result := Default(TResultadoAjuste);
  LMotivo := Trim(AMotivo);

  if AQuantidade <= 0 then
    Result.Mensagem := 'Informe uma quantidade inteira positiva.'
  else if LMotivo = '' then
    Result.Mensagem := 'Informe o motivo do ajuste.'
  else if Length(LMotivo) > TAMANHO_MOTIVO then
    Result.Mensagem := Format('O motivo deve ter no máximo %d caracteres.', [TAMANHO_MOTIVO])
  else if not FDAO.ObterProduto(AProdutoId, Result.Produto) then
    Result.Mensagem := Format('Produto %d não encontrado.', [AProdutoId]);
  if Result.Mensagem <> '' then
    Exit;

  LRepeticao := 0;
  while True do
  begin
    Inc(LRepeticao);
    FConexao.StartTransaction;
    try
      if not FDAO.LerSaldoComBloqueio(AProdutoId, LFisica, LReservada) then
      begin
        if ATipo = tmSaida then
        begin
          LFisica := 0;
          LReservada := 0;
        end
        else
        begin
          FDAO.CriarLinhaEstoque(AProdutoId);
          FDAO.LerSaldoComBloqueio(AProdutoId, LFisica, LReservada);
        end;
      end;

      if (ATipo = tmSaida) and (LFisica - LReservada < AQuantidade) then
      begin
        FConexao.Rollback;
        Result.Produto.QtdFisica := LFisica;
        Result.Produto.QtdReservada := LReservada;
        Result.Mensagem := Format('Saída recusada. Quantidade solicitada: %d. ' +
          'Disponível no momento: %d (físico %d, reservado %d).',
          [AQuantidade, LFisica - LReservada, LFisica, LReservada]);
        Exit;
      end;

      if ATipo = tmEntrada then
        LPosterior := LFisica + AQuantidade
      else
        LPosterior := LFisica - AQuantidade;

      FDAO.AtualizarFisica(AProdutoId, LPosterior);

      LMov := Default(TMovimento);
      LMov.ProdutoId := AProdutoId;
      LMov.Tipo := ATipo.Codigo;
      LMov.Quantidade := AQuantidade;
      LMov.Motivo := LMotivo;
      LMov.FisicoAnterior := LFisica;
      LMov.FisicoPosterior := LPosterior;
      FDAO.InserirMovimento(LMov);

      FConexao.Commit;

      Result.Sucesso := True;
      Result.Produto.QtdFisica := LPosterior;
      Result.Produto.QtdReservada := LReservada;
      if ATipo = tmEntrada then
        Result.Mensagem := Format('Entrada de %d unidade(s) registrada. Físico: %d → %d. Disponível: %d.',
          [AQuantidade, LFisica, LPosterior, Result.Produto.Disponivel])
      else
        Result.Mensagem := Format('Saída de %d unidade(s) registrada. Físico: %d → %d. Disponível: %d.',
          [AQuantidade, LFisica, LPosterior, Result.Produto.Disponivel]);
      Exit;
    except
      on E: Exception do
      begin
        if FConexao.InTransaction then
          FConexao.Rollback;
        if EhConflitoDeBloqueio(E) and (LRepeticao < MAX_REPETICOES) then
          Continue;
        Result.Mensagem := 'Falha ao gravar o ajuste de estoque. Nada foi alterado. Erro: ' + E.Message;
        Exit;
      end;
    end;
  end;
end;

end.
