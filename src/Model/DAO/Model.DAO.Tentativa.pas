unit Model.DAO.Tentativa;

{ IMPORTACAO_TENTATIVA. Cada operação roda em transação própria e é confirmada
  imediatamente, de modo que o histórico sobrevive ao rollback da venda. }

interface

uses
  System.SysUtils,
  FireDAC.Comp.Client,
  Model.Entidades;

type
  TTentativaDAO = class
  private
    FConexao: TFDConnection;
    function LerTentativa(AQuery: TFDQuery): TTentativa;
  public
    constructor Create(AConexao: TFDConnection);

    function Iniciar(const ACodPedidoPortal, ATentativaOrigemId: Integer): Integer;
    procedure Finalizar(const ATentativaId: Integer; const AStatus: TStatusTentativa;
      const AMensagem: string);
    function Obter(const ATentativaId: Integer; out ATentativa: TTentativa): Boolean;
  end;

implementation

uses
  Data.DB, FireDAC.Stan.Param, Model.Conexao, Model.Utils;

const
  TAMANHO_MENSAGEM = 500;
  SQL_TENTATIVA =
    'SELECT ID, COD_PEDIDO_PORTAL, INICIO, FIM, STATUS, MENSAGEM, TENTATIVA_ORIGEM_ID ' +
    '  FROM IMPORTACAO_TENTATIVA ';

{ TTentativaDAO }

constructor TTentativaDAO.Create(AConexao: TFDConnection);
begin
  inherited Create;
  FConexao := AConexao;
end;

function TTentativaDAO.LerTentativa(AQuery: TFDQuery): TTentativa;
begin
  Result.Id := AQuery.FieldByName('ID').AsInteger;
  Result.CodPedidoPortal := AQuery.FieldByName('COD_PEDIDO_PORTAL').AsInteger;
  Result.Inicio := AQuery.FieldByName('INICIO').AsDateTime;
  if AQuery.FieldByName('FIM').IsNull then
    Result.Fim := 0
  else
    Result.Fim := AQuery.FieldByName('FIM').AsDateTime;
  Result.Status := TStatusTentativa.DeCodigo(AQuery.FieldByName('STATUS').AsString);
  Result.Mensagem := AQuery.FieldByName('MENSAGEM').AsString;
  Result.TentativaOrigemId := AQuery.FieldByName('TENTATIVA_ORIGEM_ID').AsInteger;
end;

function TTentativaDAO.Iniciar(const ACodPedidoPortal, ATentativaOrigemId: Integer): Integer;
var
  LQuery: TFDQuery;
begin
  LQuery := NovaQuery(FConexao, 'SELECT GEN_ID(GEN_TENTATIVA, 1) AS ID FROM RDB$DATABASE');
  try
    FConexao.StartTransaction;
    try
      LQuery.Open;
      Result := LQuery.FieldByName('ID').AsInteger;
      LQuery.Close;

      LQuery.SQL.Text :=
        'INSERT INTO IMPORTACAO_TENTATIVA (ID, COD_PEDIDO_PORTAL, INICIO, STATUS, TENTATIVA_ORIGEM_ID) ' +
        'VALUES (:ID, :COD, CURRENT_TIMESTAMP, :STATUS, :ORIGEM)';
      LQuery.ParamByName('ID').AsInteger := Result;
      LQuery.ParamByName('COD').AsInteger := ACodPedidoPortal;
      LQuery.ParamByName('STATUS').AsString := stEmAndamento.Codigo;
      LQuery.ParamByName('ORIGEM').DataType := ftInteger;
      if ATentativaOrigemId > 0 then
        LQuery.ParamByName('ORIGEM').AsInteger := ATentativaOrigemId
      else
        LQuery.ParamByName('ORIGEM').Clear;
      LQuery.ExecSQL;

      FConexao.Commit;
    except
      FConexao.Rollback;
      raise;
    end;
  finally
    LQuery.Free;
  end;
end;

procedure TTentativaDAO.Finalizar(const ATentativaId: Integer;
  const AStatus: TStatusTentativa; const AMensagem: string);
var
  LQuery: TFDQuery;
begin
  LQuery := NovaQuery(FConexao,
    'UPDATE IMPORTACAO_TENTATIVA SET FIM = CURRENT_TIMESTAMP, STATUS = :STATUS, ' +
    '       MENSAGEM = :MENSAGEM WHERE ID = :ID');
  try
    FConexao.StartTransaction;
    try
      LQuery.ParamByName('STATUS').AsString := AStatus.Codigo;
      LQuery.ParamByName('MENSAGEM').AsString := LimitarTexto(TextoEmUmaLinha(AMensagem), TAMANHO_MENSAGEM);
      LQuery.ParamByName('ID').AsInteger := ATentativaId;
      LQuery.ExecSQL;
      FConexao.Commit;
    except
      FConexao.Rollback;
      raise;
    end;
  finally
    LQuery.Free;
  end;
end;

function TTentativaDAO.Obter(const ATentativaId: Integer; out ATentativa: TTentativa): Boolean;
var
  LQuery: TFDQuery;
begin
  LQuery := NovaQuery(FConexao, SQL_TENTATIVA + 'WHERE ID = :ID');
  try
    LQuery.ParamByName('ID').AsInteger := ATentativaId;
    LQuery.Open;
    Result := not LQuery.IsEmpty;
    if Result then
      ATentativa := LerTentativa(LQuery);
  finally
    LQuery.Free;
  end;
end;


end.
