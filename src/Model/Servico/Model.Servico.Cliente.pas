unit Model.Servico.Cliente;

interface

uses
  System.SysUtils,
  FireDAC.Comp.Client,
  Model.Entidades, Model.DAO.Cliente;

type
  TResultadoCadastro = record
    Sucesso: Boolean;
    Mensagem: string;
    Cliente: TCliente;
  end;

  TClienteServico = class
  private
    FConexao: TFDConnection;
    FDAO: TClienteDAO;
    function MensagemDuplicidade(const AExistente: TCliente): string;
  public
    constructor Create(AConexao: TFDConnection);
    destructor Destroy; override;
    function Cadastrar(const ACodPortal: Integer; const ANome: string): TResultadoCadastro;
  end;

const
  TAMANHO_NOME_CLIENTE = 100;

implementation

uses
  Model.Conexao;

const
  MAX_REPETICOES = 5;

{ TClienteServico }

constructor TClienteServico.Create(AConexao: TFDConnection);
begin
  inherited Create;
  FConexao := AConexao;
  FDAO := TClienteDAO.Create(AConexao);
end;

destructor TClienteServico.Destroy;
begin
  FDAO.Free;
  inherited;
end;


function TClienteServico.MensagemDuplicidade(const AExistente: TCliente): string;
begin
  Result := Format('O código do portal %d já está em uso pelo cliente %d - %s. ' +
    'O cadastro existente foi preservado.', [AExistente.CodPortal, AExistente.Id, AExistente.Nome]);
end;

function TClienteServico.Cadastrar(const ACodPortal: Integer;
  const ANome: string): TResultadoCadastro;
var
  LNome: string;
  LExistente: TCliente;
  LRepeticao: Integer;
begin
  Result := Default(TResultadoCadastro);
  LNome := Trim(ANome);

  if ACodPortal <= 0 then
    Result.Mensagem := 'Informe um código do portal inteiro positivo.'
  else if LNome = '' then
    Result.Mensagem := 'Informe o nome do cliente.'
  else if Length(LNome) > TAMANHO_NOME_CLIENTE then
    Result.Mensagem := Format('O nome deve ter no máximo %d caracteres.', [TAMANHO_NOME_CLIENTE])
  else if FDAO.BuscarPorCodPortal(ACodPortal, LExistente) then
    Result.Mensagem := MensagemDuplicidade(LExistente);
  if Result.Mensagem <> '' then
    Exit;

  LRepeticao := 0;
  while True do
  begin
    Inc(LRepeticao);
    FConexao.StartTransaction;
    try
      Result.Cliente.Id := FDAO.ProximoId;
      Result.Cliente.CodPortal := ACodPortal;
      Result.Cliente.Nome := LNome;
      FDAO.Inserir(Result.Cliente);
      FConexao.Commit;

      Result.Sucesso := True;
      Result.Mensagem := Format('Cliente %d - %s cadastrado com o código do portal %d.',
        [Result.Cliente.Id, LNome, ACodPortal]);
      Exit;
    except
      on E: Exception do
      begin
        if FConexao.InTransaction then
          FConexao.Rollback;

        if EhViolacaoDeUnicidade(E) or EhConflitoDeBloqueio(E) then
        begin
          // Outra sessão gravou antes: ou o mesmo código do portal (duplicidade)
          // ou o mesmo ID interno (repete com o próximo ID).
          if FDAO.BuscarPorCodPortal(ACodPortal, LExistente) then
          begin
            Result := Default(TResultadoCadastro);
            Result.Mensagem := MensagemDuplicidade(LExistente);
            Exit;
          end;
          if LRepeticao < MAX_REPETICOES then
            Continue;
        end;

        Result := Default(TResultadoCadastro);
        Result.Mensagem := 'Falha ao gravar o cliente. Nada foi alterado. Erro: ' + E.Message;
        Exit;
      end;
    end;
  end;
end;

end.
