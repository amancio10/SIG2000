unit Model.DAO.Pedido;

interface

uses
  System.SysUtils, System.Generics.Collections,
  FireDAC.Comp.Client,
  Model.Entidades;

type
  TPedidoDAO = class
  private
    FConexao: TFDConnection;
  public
    constructor Create(AConexao: TFDConnection);

    function BuscarPorCodPortal(const ACodPortal: Integer; out APedido: TPedido): Boolean;
    function ListarItens(const APedidoId: Integer): TArray<TPedidoItem>;

    function InserirCabecalho(const ACodPortal, AClienteId: Integer;
      const ATotalLiquido: Currency): Integer;
    procedure InserirItem(const APedidoId: Integer; const AItem: TPedidoItem);
  end;

implementation

uses
  Data.DB, FireDAC.Stan.Param, Model.Conexao;

const
  SQL_PEDIDO =
    'SELECT PE.ID, PE.COD_PORTAL, PE.CLIENTE_ID, C.COD_PORTAL AS CLIENTE_COD_PORTAL, ' +
    '       C.NOME AS CLIENTE_NOME, PE.DATA_IMPORTACAO, PE.TOTAL_LIQUIDO ' +
    '  FROM PEDIDO PE JOIN CLIENTE C ON C.ID = PE.CLIENTE_ID ';

function LerPedido(AQuery: TFDQuery): TPedido;
begin
  Result.Id := AQuery.FieldByName('ID').AsInteger;
  Result.CodPortal := AQuery.FieldByName('COD_PORTAL').AsInteger;
  Result.ClienteId := AQuery.FieldByName('CLIENTE_ID').AsInteger;
  Result.ClienteCodPortal := AQuery.FieldByName('CLIENTE_COD_PORTAL').AsInteger;
  Result.ClienteNome := AQuery.FieldByName('CLIENTE_NOME').AsString;
  Result.DataImportacao := AQuery.FieldByName('DATA_IMPORTACAO').AsDateTime;
  Result.TotalLiquido := AQuery.FieldByName('TOTAL_LIQUIDO').AsCurrency;
end;

{ TPedidoDAO }

constructor TPedidoDAO.Create(AConexao: TFDConnection);
begin
  inherited Create;
  FConexao := AConexao;
end;

function TPedidoDAO.BuscarPorCodPortal(const ACodPortal: Integer; out APedido: TPedido): Boolean;
var
  LQuery: TFDQuery;
begin
  LQuery := NovaQuery(FConexao, SQL_PEDIDO + 'WHERE PE.COD_PORTAL = :COD');
  try
    LQuery.ParamByName('COD').AsInteger := ACodPortal;
    LQuery.Open;
    Result := not LQuery.IsEmpty;
    if Result then
      APedido := LerPedido(LQuery);
  finally
    LQuery.Free;
  end;
end;


function TPedidoDAO.ListarItens(const APedidoId: Integer): TArray<TPedidoItem>;
var
  LQuery: TFDQuery;
  LLista: TList<TPedidoItem>;
  LItem: TPedidoItem;
begin
  LQuery := NovaQuery(FConexao,
    'SELECT I.SEQUENCIA, I.PRODUTO_ID, P.COD_PORTAL, P.DESCRICAO, I.QUANTIDADE, ' +
    '       I.PRECO_UNITARIO, I.TOTAL_LIQUIDO ' +
    '  FROM PEDIDO_ITEM I JOIN PRODUTO P ON P.ID = I.PRODUTO_ID ' +
    ' WHERE I.PEDIDO_ID = :ID ORDER BY I.SEQUENCIA');
  LLista := TList<TPedidoItem>.Create;
  try
    LQuery.ParamByName('ID').AsInteger := APedidoId;
    LQuery.Open;
    while not LQuery.Eof do
    begin
      LItem.Sequencia := LQuery.FieldByName('SEQUENCIA').AsInteger;
      LItem.ProdutoId := LQuery.FieldByName('PRODUTO_ID').AsInteger;
      LItem.ProdutoCodPortal := LQuery.FieldByName('COD_PORTAL').AsInteger;
      LItem.ProdutoDescricao := LQuery.FieldByName('DESCRICAO').AsString;
      LItem.Quantidade := LQuery.FieldByName('QUANTIDADE').AsInteger;
      LItem.PrecoUnitario := LQuery.FieldByName('PRECO_UNITARIO').AsCurrency;
      LItem.TotalLiquido := LQuery.FieldByName('TOTAL_LIQUIDO').AsCurrency;
      LLista.Add(LItem);
      LQuery.Next;
    end;
    Result := LLista.ToArray;
  finally
    LLista.Free;
    LQuery.Free;
  end;
end;

function TPedidoDAO.InserirCabecalho(const ACodPortal, AClienteId: Integer;
  const ATotalLiquido: Currency): Integer;
var
  LQuery: TFDQuery;
begin
  LQuery := NovaQuery(FConexao, 'SELECT GEN_ID(GEN_PEDIDO, 1) AS ID FROM RDB$DATABASE');
  try
    LQuery.Open;
    Result := LQuery.FieldByName('ID').AsInteger;
    LQuery.Close;

    LQuery.SQL.Text :=
      'INSERT INTO PEDIDO (ID, COD_PORTAL, CLIENTE_ID, DATA_IMPORTACAO, TOTAL_LIQUIDO) ' +
      'VALUES (:ID, :COD, :CLIENTE, CURRENT_TIMESTAMP, :TOTAL)';
    LQuery.ParamByName('ID').AsInteger := Result;
    LQuery.ParamByName('COD').AsInteger := ACodPortal;
    LQuery.ParamByName('CLIENTE').AsInteger := AClienteId;
    LQuery.ParamByName('TOTAL').AsCurrency := ATotalLiquido;
    LQuery.ExecSQL;
  finally
    LQuery.Free;
  end;
end;

procedure TPedidoDAO.InserirItem(const APedidoId: Integer; const AItem: TPedidoItem);
var
  LQuery: TFDQuery;
begin
  LQuery := NovaQuery(FConexao,
    'INSERT INTO PEDIDO_ITEM (PEDIDO_ID, SEQUENCIA, PRODUTO_ID, QUANTIDADE, ' +
    '  PRECO_UNITARIO, TOTAL_LIQUIDO) VALUES (:PEDIDO, :SEQ, :PRODUTO, :QTD, :PRECO, :TOTAL)');
  try
    LQuery.ParamByName('PEDIDO').AsInteger := APedidoId;
    LQuery.ParamByName('SEQ').AsInteger := AItem.Sequencia;
    LQuery.ParamByName('PRODUTO').AsInteger := AItem.ProdutoId;
    LQuery.ParamByName('QTD').AsInteger := AItem.Quantidade;
    LQuery.ParamByName('PRECO').AsCurrency := AItem.PrecoUnitario;
    LQuery.ParamByName('TOTAL').AsCurrency := AItem.TotalLiquido;
    LQuery.ExecSQL;
  finally
    LQuery.Free;
  end;
end;

end.
