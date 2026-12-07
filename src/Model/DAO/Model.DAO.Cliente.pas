unit Model.DAO.Cliente;

interface

uses
  System.SysUtils,
  FireDAC.Comp.Client,
  Model.Entidades;

type
  TClienteDAO = class
  private
    FConexao: TFDConnection;
  public
    constructor Create(AConexao: TFDConnection);
    function BuscarPorCodPortal(const ACodPortal: Integer; out ACliente: TCliente): Boolean;
    function ProximoId: Integer;
    procedure Inserir(const ACliente: TCliente);
  end;

implementation

uses
  Data.DB, FireDAC.Stan.Param, FireDAC.Comp.DataSet, Model.Conexao;

const
  SQL_BASE = 'SELECT ID, COD_PORTAL, NOME FROM CLIENTE ';

function LerCliente(AQuery: TFDQuery): TCliente;
begin
  Result.Id := AQuery.FieldByName('ID').AsInteger;
  Result.CodPortal := AQuery.FieldByName('COD_PORTAL').AsInteger;
  Result.Nome := AQuery.FieldByName('NOME').AsString;
end;

{ TClienteDAO }

constructor TClienteDAO.Create(AConexao: TFDConnection);
begin
  inherited Create;
  FConexao := AConexao;
end;


function TClienteDAO.BuscarPorCodPortal(const ACodPortal: Integer; out ACliente: TCliente): Boolean;
var
  LQuery: TFDQuery;
begin
  LQuery := NovaQuery(FConexao, SQL_BASE + 'WHERE COD_PORTAL = :COD');
  try
    LQuery.ParamByName('COD').AsInteger := ACodPortal;
    LQuery.Open;
    Result := not LQuery.IsEmpty;
    if Result then
      ACliente := LerCliente(LQuery);
  finally
    LQuery.Free;
  end;
end;

function TClienteDAO.ProximoId: Integer;
var
  LQuery: TFDQuery;
begin
  // O schema não fornece gerador para CLIENTE. Colisões entre instâncias
  // são tratadas pelo serviço, que repete a inserção ao violar a PK.
  LQuery := NovaQuery(FConexao, 'SELECT COALESCE(MAX(ID), 1000) + 1 AS PROXIMO FROM CLIENTE');
  try
    LQuery.Open;
    Result := LQuery.FieldByName('PROXIMO').AsInteger;
  finally
    LQuery.Free;
  end;
end;

procedure TClienteDAO.Inserir(const ACliente: TCliente);
var
  LQuery: TFDQuery;
begin
  LQuery := NovaQuery(FConexao,
    'INSERT INTO CLIENTE (ID, COD_PORTAL, NOME) VALUES (:ID, :COD, :NOME)');
  try
    LQuery.ParamByName('ID').AsInteger := ACliente.Id;
    LQuery.ParamByName('COD').AsInteger := ACliente.CodPortal;
    LQuery.ParamByName('NOME').AsString := ACliente.Nome;
    LQuery.ExecSQL;
  finally
    LQuery.Free;
  end;
end;

end.
