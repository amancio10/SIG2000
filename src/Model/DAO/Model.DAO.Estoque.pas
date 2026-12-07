unit Model.DAO.Estoque;

{ Acesso a PRODUTO, ESTOQUE e MOVIMENTO_ESTOQUE. }

interface

uses
  System.SysUtils,
  FireDAC.Comp.Client,
  Model.Entidades;

type
  TEstoqueDAO = class
  private
    FConexao: TFDConnection;
  public
    constructor Create(AConexao: TFDConnection);

    function ObterProduto(const AProdutoId: Integer; out AProduto: TProdutoEstoque): Boolean;
    function BuscarProdutoPorCodPortal(const ACodPortal: Integer; out AProduto: TProdutoEstoque): Boolean;

    { Lê o saldo e bloqueia a linha de ESTOQUE até o fim da transação corrente
      (SELECT ... WITH LOCK). Se outra transação estiver com a linha bloqueada,
      aguarda o término dela e devolve o valor já confirmado. }
    function LerSaldoComBloqueio(const AProdutoId: Integer;
      out AFisica, AReservada: Integer): Boolean;
    procedure CriarLinhaEstoque(const AProdutoId: Integer);
    procedure AtualizarFisica(const AProdutoId, ANovaFisica: Integer);
    procedure Reservar(const AProdutoId, AQuantidade: Integer);

    procedure InserirMovimento(const AMovimento: TMovimento);
  end;

implementation

uses
  Data.DB, FireDAC.Stan.Param, Model.Conexao;

const
  SQL_PRODUTO =
    'SELECT P.ID, P.COD_PORTAL, P.DESCRICAO, ' +
    '       COALESCE(E.QTD_FISICA, 0) AS QTD_FISICA, ' +
    '       COALESCE(E.QTD_RESERVADA, 0) AS QTD_RESERVADA ' +
    '  FROM PRODUTO P LEFT JOIN ESTOQUE E ON E.PRODUTO_ID = P.ID ';

function LerProduto(AQuery: TFDQuery): TProdutoEstoque;
begin
  Result.Id := AQuery.FieldByName('ID').AsInteger;
  Result.CodPortal := AQuery.FieldByName('COD_PORTAL').AsInteger;
  Result.Descricao := AQuery.FieldByName('DESCRICAO').AsString;
  Result.QtdFisica := AQuery.FieldByName('QTD_FISICA').AsInteger;
  Result.QtdReservada := AQuery.FieldByName('QTD_RESERVADA').AsInteger;
end;

{ TEstoqueDAO }

constructor TEstoqueDAO.Create(AConexao: TFDConnection);
begin
  inherited Create;
  FConexao := AConexao;
end;


function TEstoqueDAO.ObterProduto(const AProdutoId: Integer; out AProduto: TProdutoEstoque): Boolean;
var
  LQuery: TFDQuery;
begin
  LQuery := NovaQuery(FConexao, SQL_PRODUTO + 'WHERE P.ID = :ID');
  try
    LQuery.ParamByName('ID').AsInteger := AProdutoId;
    LQuery.Open;
    Result := not LQuery.IsEmpty;
    if Result then
      AProduto := LerProduto(LQuery);
  finally
    LQuery.Free;
  end;
end;

function TEstoqueDAO.BuscarProdutoPorCodPortal(const ACodPortal: Integer;
  out AProduto: TProdutoEstoque): Boolean;
var
  LQuery: TFDQuery;
begin
  LQuery := NovaQuery(FConexao, SQL_PRODUTO + 'WHERE P.COD_PORTAL = :COD');
  try
    LQuery.ParamByName('COD').AsInteger := ACodPortal;
    LQuery.Open;
    Result := not LQuery.IsEmpty;
    if Result then
      AProduto := LerProduto(LQuery);
  finally
    LQuery.Free;
  end;
end;

function TEstoqueDAO.LerSaldoComBloqueio(const AProdutoId: Integer;
  out AFisica, AReservada: Integer): Boolean;
var
  LQuery: TFDQuery;
begin
  LQuery := NovaQuery(FConexao,
    'SELECT QTD_FISICA, QTD_RESERVADA FROM ESTOQUE WHERE PRODUTO_ID = :ID WITH LOCK');
  try
    LQuery.ParamByName('ID').AsInteger := AProdutoId;
    LQuery.Open;
    Result := not LQuery.IsEmpty;
    if Result then
    begin
      AFisica := LQuery.FieldByName('QTD_FISICA').AsInteger;
      AReservada := LQuery.FieldByName('QTD_RESERVADA').AsInteger;
    end
    else
    begin
      AFisica := 0;
      AReservada := 0;
    end;
  finally
    LQuery.Free;
  end;
end;

procedure TEstoqueDAO.CriarLinhaEstoque(const AProdutoId: Integer);
var
  LQuery: TFDQuery;
begin
  LQuery := NovaQuery(FConexao,
    'INSERT INTO ESTOQUE (PRODUTO_ID, QTD_FISICA, QTD_RESERVADA) VALUES (:ID, 0, 0)');
  try
    LQuery.ParamByName('ID').AsInteger := AProdutoId;
    LQuery.ExecSQL;
  finally
    LQuery.Free;
  end;
end;

procedure TEstoqueDAO.AtualizarFisica(const AProdutoId, ANovaFisica: Integer);
var
  LQuery: TFDQuery;
begin
  LQuery := NovaQuery(FConexao,
    'UPDATE ESTOQUE SET QTD_FISICA = :FISICA WHERE PRODUTO_ID = :ID');
  try
    LQuery.ParamByName('FISICA').AsInteger := ANovaFisica;
    LQuery.ParamByName('ID').AsInteger := AProdutoId;
    LQuery.ExecSQL;
    if LQuery.RowsAffected <> 1 then
      raise Exception.CreateFmt('Linha de estoque do produto %d não encontrada.', [AProdutoId]);
  finally
    LQuery.Free;
  end;
end;

procedure TEstoqueDAO.Reservar(const AProdutoId, AQuantidade: Integer);
var
  LQuery: TFDQuery;
begin
  // A condição de saldo no WHERE é uma segunda barreira (além do bloqueio e do
  // CHECK da tabela): a reserva nunca ultrapassa o físico.
  LQuery := NovaQuery(FConexao,
    'UPDATE ESTOQUE SET QTD_RESERVADA = QTD_RESERVADA + :QTD ' +
    ' WHERE PRODUTO_ID = :ID AND QTD_FISICA - QTD_RESERVADA >= :QTD');
  try
    LQuery.ParamByName('QTD').AsInteger := AQuantidade;
    LQuery.ParamByName('ID').AsInteger := AProdutoId;
    LQuery.ExecSQL;
    if LQuery.RowsAffected <> 1 then
      raise Exception.CreateFmt('Saldo do produto %d mudou durante a reserva.', [AProdutoId]);
  finally
    LQuery.Free;
  end;
end;

procedure TEstoqueDAO.InserirMovimento(const AMovimento: TMovimento);
var
  LQuery: TFDQuery;
begin
  LQuery := NovaQuery(FConexao,
    'INSERT INTO MOVIMENTO_ESTOQUE (ID, PRODUTO_ID, DATA_HORA, TIPO, QUANTIDADE, ' +
    '  MOTIVO, FISICO_ANTERIOR, FISICO_POSTERIOR) ' +
    'VALUES (GEN_ID(GEN_MOVIMENTO, 1), :PRODUTO, CURRENT_TIMESTAMP, :TIPO, :QTD, ' +
    '  :MOTIVO, :ANTERIOR, :POSTERIOR)');
  try
    LQuery.ParamByName('PRODUTO').AsInteger := AMovimento.ProdutoId;
    LQuery.ParamByName('TIPO').AsString := AMovimento.Tipo;
    LQuery.ParamByName('QTD').AsInteger := AMovimento.Quantidade;
    LQuery.ParamByName('MOTIVO').AsString := AMovimento.Motivo;
    LQuery.ParamByName('ANTERIOR').AsInteger := AMovimento.FisicoAnterior;
    LQuery.ParamByName('POSTERIOR').AsInteger := AMovimento.FisicoPosterior;
    LQuery.ExecSQL;
  finally
    LQuery.Free;
  end;
end;


end.
