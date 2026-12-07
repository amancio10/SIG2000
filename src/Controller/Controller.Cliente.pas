unit Controller.Cliente;

interface

uses
  System.SysUtils,
  Model.Entidades, Model.Servico.Cliente;

type
  TClienteController = class
  private
    FServico: TClienteServico;
  public
    constructor Create;
    destructor Destroy; override;
    function Cadastrar(const ACodPortalTexto, ANome: string): TResultadoCadastro;
  end;

implementation

uses
  Model.Conexao;

{ TClienteController }

constructor TClienteController.Create;
begin
  inherited Create;
  FServico := TClienteServico.Create(dmConexao.fdConexao);
end;

destructor TClienteController.Destroy;
begin
  FServico.Free;
  inherited;
end;

function TClienteController.Cadastrar(const ACodPortalTexto, ANome: string): TResultadoCadastro;
var
  LCodPortal: Integer;
begin
  if not TryStrToInt(Trim(ACodPortalTexto), LCodPortal) or (LCodPortal <= 0) then
  begin
    Result := Default(TResultadoCadastro);
    Result.Mensagem := 'Informe um código do portal inteiro positivo.';
    Exit;
  end;
  Result := FServico.Cadastrar(LCodPortal, ANome);
end;

end.
