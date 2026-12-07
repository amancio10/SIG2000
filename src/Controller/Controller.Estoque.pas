unit Controller.Estoque;

interface

uses
  System.SysUtils,
  Model.Entidades, Model.Servico.Estoque;

type
  TEstoqueController = class
  private
    FServico: TEstoqueServico;
  public
    constructor Create;
    destructor Destroy; override;
    { Saldo confirmado mais recente do produto. }
    function ObterProduto(const AProdutoId: Integer; out AProduto: TProdutoEstoque): Boolean;
    function RegistrarMovimento(const AProdutoId: Integer; const ATipo: TTipoMovimento;
      const AQuantidadeTexto, AMotivo: string): TResultadoAjuste;
  end;

implementation

uses
  Model.Conexao, Model.DAO.Estoque;

{ TEstoqueController }

constructor TEstoqueController.Create;
begin
  inherited Create;
  FServico := TEstoqueServico.Create(dmConexao.fdConexao);
end;

destructor TEstoqueController.Destroy;
begin
  FServico.Free;
  inherited;
end;

function TEstoqueController.ObterProduto(const AProdutoId: Integer;
  out AProduto: TProdutoEstoque): Boolean;
var
  LDAO: TEstoqueDAO;
begin
  LDAO := TEstoqueDAO.Create(dmConexao.fdConexao);
  try
    Result := LDAO.ObterProduto(AProdutoId, AProduto);
  finally
    LDAO.Free;
  end;
end;

function TEstoqueController.RegistrarMovimento(const AProdutoId: Integer;
  const ATipo: TTipoMovimento; const AQuantidadeTexto, AMotivo: string): TResultadoAjuste;
var
  LQuantidade: Integer;
begin
  if not TryStrToInt(Trim(AQuantidadeTexto), LQuantidade) or (LQuantidade <= 0) then
  begin
    Result := Default(TResultadoAjuste);
    ObterProduto(AProdutoId, Result.Produto);
    Result.Mensagem := 'Informe uma quantidade inteira positiva.';
    Exit;
  end;
  Result := FServico.RegistrarMovimento(AProdutoId, ATipo, LQuantidade, AMotivo);
end;

end.
