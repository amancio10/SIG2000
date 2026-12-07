unit Model.Entidades;

{ Entidades (DTOs) trafegadas entre Model, Controller e View. }

interface

uses
  System.SysUtils;

type
  TStatusTentativa = (
    stEmAndamento,
    stImportado,
    stJaImportado,
    stNaoEncontrado,
    stFalhaAutenticacao,
    stFalhaApi,
    stRejeitadoCadastro,
    stEstoqueInsuficiente,
    stFalhaGravacao);

  TStatusTentativaHelper = record helper for TStatusTentativa
    function Codigo: string;
    function Descricao: string;
    { Encerrada com falha ou rejeição: pode ser reprocessada pelo histórico. }
    function PermiteReprocessar: Boolean;
    class function DeCodigo(const ACodigo: string): TStatusTentativa; static;
  end;

  TTipoMovimento = (tmEntrada, tmSaida);

  TTipoMovimentoHelper = record helper for TTipoMovimento
    function Codigo: string;
  end;

  TCliente = record
    Id: Integer;
    CodPortal: Integer;
    Nome: string;
  end;

  TProdutoEstoque = record
    Id: Integer;
    CodPortal: Integer;
    Descricao: string;
    QtdFisica: Integer;
    QtdReservada: Integer;
    function Disponivel: Integer;
  end;

  TPedido = record
    Id: Integer;
    CodPortal: Integer;
    ClienteId: Integer;
    ClienteCodPortal: Integer;
    ClienteNome: string;
    DataImportacao: TDateTime;
    TotalLiquido: Currency;
  end;

  TPedidoItem = record
    Sequencia: Integer;
    ProdutoId: Integer;
    ProdutoCodPortal: Integer;
    ProdutoDescricao: string;
    Quantidade: Integer;
    PrecoUnitario: Currency;
    TotalLiquido: Currency;
  end;

  TTentativa = record
    Id: Integer;
    CodPedidoPortal: Integer;
    Inicio: TDateTime;
    Fim: TDateTime;           // 0 enquanto EM_ANDAMENTO
    Status: TStatusTentativa;
    Mensagem: string;
    TentativaOrigemId: Integer; // 0 quando não é reprocessamento
  end;

  TMovimento = record
    Id: Integer;
    ProdutoId: Integer;
    ProdutoDescricao: string;
    DataHora: TDateTime;
    Tipo: string;
    Quantidade: Integer;
    Motivo: string;
    FisicoAnterior: Integer;
    FisicoPosterior: Integer;
  end;

  { Pedido como recebido do portal (DummyJSON /auth/carts/<id>). }
  TPortalItem = record
    ProdutoCodPortal: Integer;
    Quantidade: Integer;
    PrecoUnitario: Currency;
    TotalLiquido: Currency;
  end;

  TPortalPedido = record
    CodPortal: Integer;
    ClienteCodPortal: Integer;
    Itens: TArray<TPortalItem>;
  end;

implementation

const
  CODIGOS_STATUS: array[TStatusTentativa] of string = (
    'EM_ANDAMENTO', 'IMPORTADO', 'JA_IMPORTADO', 'NAO_ENCONTRADO',
    'FALHA_AUTENTICACAO', 'FALHA_API', 'REJEITADO_CADASTRO',
    'ESTOQUE_INSUFICIENTE', 'FALHA_GRAVACAO');

  DESCRICOES_STATUS: array[TStatusTentativa] of string = (
    'Em andamento', 'Importado', 'Já importado', 'Não encontrado',
    'Falha de autenticação', 'Falha na API', 'Rejeitado (cadastro)',
    'Estoque insuficiente', 'Falha de gravação');

{ TStatusTentativaHelper }

function TStatusTentativaHelper.Codigo: string;
begin
  Result := CODIGOS_STATUS[Self];
end;

function TStatusTentativaHelper.Descricao: string;
begin
  Result := DESCRICOES_STATUS[Self];
end;

function TStatusTentativaHelper.PermiteReprocessar: Boolean;
begin
  Result := Self in [stNaoEncontrado, stFalhaAutenticacao, stFalhaApi,
    stRejeitadoCadastro, stEstoqueInsuficiente, stFalhaGravacao];
end;

class function TStatusTentativaHelper.DeCodigo(const ACodigo: string): TStatusTentativa;
begin
  for Result := Low(TStatusTentativa) to High(TStatusTentativa) do
    if SameText(CODIGOS_STATUS[Result], Trim(ACodigo)) then
      Exit;
  raise EArgumentException.CreateFmt('Status de tentativa desconhecido: %s', [ACodigo]);
end;

{ TTipoMovimentoHelper }

function TTipoMovimentoHelper.Codigo: string;
begin
  if Self = tmEntrada then
    Result := 'ENTRADA'
  else
    Result := 'SAIDA';
end;

{ TProdutoEstoque }

function TProdutoEstoque.Disponivel: Integer;
begin
  Result := QtdFisica - QtdReservada;
end;

end.
