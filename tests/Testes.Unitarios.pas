unit Testes.Unitarios;

{ Testes sem banco e sem rede: conversões, status das tentativas, leitura das
  mensagens e o protocolo do portal (login -> 401 -> renovação -> uma única
  repetição), com um transporte falso que registra cada chamada. }

interface

uses
  System.SysUtils, System.Classes, System.JSON,
  DUnitX.TestFramework,
  Model.Entidades, Model.Utils, Model.Portal.Transporte, Model.Portal.Cliente;

type
  { Transporte falso: devolve os status programados e registra as chamadas. }
  TTransporteRoteiro = class(TInterfacedObject, IPortalTransporte)
  private
    FLogins: Integer;
    FRefreshes: Integer;
    FIndiceBusca: Integer;
  public
    StatusLogin: Integer;
    StatusRefresh: Integer;
    { Um status por GET; o último se repete. 0 = falha de comunicação. }
    Buscas: TArray<Integer>;
    CorpoCarrinho: string;
    Chamadas: TStringList;   // "METODO rota [bearer]"
    constructor Create;
    destructor Destroy; override;
    function Executar(const AMetodo, ARota, ACorpoJson, ATokenBearer: string): TRespostaHttp;
    function QuantidadeDe(const AMetodoERota: string): Integer;
  end;

  [TestFixture]
  TTestesConversao = class
  public
    [Test]
    procedure ArredondarMoeda_MeioParaCima;
    [Test]
    procedure ArredondarMoeda_Negativos;
    [Test]
    procedure JsonParaMoeda_PreservaODecimalDoTexto;
    [Test]
    procedure JsonParaMoeda_RecusaValorNaoNumerico;
    [Test]
    procedure LimitarTexto_CortaComReticencias;
    [Test]
    procedure TextoEmUmaLinha_JuntaAsLinhas;
  end;

  [TestFixture]
  TTestesStatus = class
  public
    [Test]
    procedure Codigos_IdaEVolta;
    [Test]
    procedure DeCodigo_RecusaCodigoDesconhecido;
    [Test]
    procedure PermiteReprocessar_SoFalhasERejeicoes;
    [Test]
    procedure ClienteAusente_LidoDaMensagem;
  end;

  [TestFixture]
  TTestesProtocoloPortal = class
  private
    FTransporte: TTransporteRoteiro;
    FTransporteRef: IPortalTransporte;
    FCliente: TPortalCliente;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure Sucesso_LoginEBuscaComToken;
    [Test]
    procedure Sucesso_LeItensComValoresExatos;
    [Test]
    procedure Sessao_ReaproveitadaEntreConsultas;
    [Test]
    procedure CA08a_401_RenovaERepeteUmaUnicaVez;
    [Test]
    procedure CA08b_401_RenovacaoRecusada;
    [Test]
    procedure Repeticao_Com401_NaoTentaDeNovo;
    [Test]
    procedure LoginRecusado;
    [Test]
    procedure CA09a_404_NaoEncontrado;
    [Test]
    procedure CA09b_503_FalhaApi;
    [Test]
    procedure SemResposta_FalhaApi;
    [Test]
    procedure RespostaInvalida_FalhaApi;
    [Test]
    procedure PedidoDiferenteDoSolicitado_FalhaApi;
  end;

implementation

uses
  Model.Servico.Importacao;

const
  CARRINHO_1 =
    '{"id":1,"userId":1,"products":[' +
    '{"id":162,"price":29.99,"quantity":4,"discountedTotal":105.41},' +
    '{"id":113,"price":3999.99,"quantity":3,"discountedTotal":10547.97}]}';

{ TTransporteRoteiro }

constructor TTransporteRoteiro.Create;
begin
  inherited Create;
  StatusLogin := 200;
  StatusRefresh := 200;
  Buscas := [200];
  CorpoCarrinho := CARRINHO_1;
  Chamadas := TStringList.Create;
end;

destructor TTransporteRoteiro.Destroy;
begin
  Chamadas.Free;
  inherited;
end;

function TTransporteRoteiro.QuantidadeDe(const AMetodoERota: string): Integer;
var
  LChamada: string;
begin
  Result := 0;
  for LChamada in Chamadas do
    if LChamada.StartsWith(AMetodoERota) then
      Inc(Result);
end;

function TTransporteRoteiro.Executar(const AMetodo, ARota, ACorpoJson,
  ATokenBearer: string): TRespostaHttp;
var
  LStatus: Integer;
begin
  Chamadas.Add(Format('%s %s [%s]', [AMetodo, ARota, ATokenBearer]));
  Result.Corpo := '{"message":"roteiro"}';

  if ARota = '/auth/login' then
  begin
    Inc(FLogins);
    Result.Status := StatusLogin;
    if StatusLogin = 200 then
      Result.Corpo := Format('{"accessToken":"acesso-%d","refreshToken":"renova-%d"}', [FLogins, FLogins]);
    Exit;
  end;

  if ARota = '/auth/refresh' then
  begin
    Inc(FRefreshes);
    Result.Status := StatusRefresh;
    if StatusRefresh = 200 then
      Result.Corpo := Format('{"accessToken":"renovado-%d","refreshToken":"renova-r%d"}', [FRefreshes, FRefreshes]);
    Exit;
  end;

  if FIndiceBusca < Length(Buscas) then
    LStatus := Buscas[FIndiceBusca]
  else
    LStatus := Buscas[High(Buscas)];
  Inc(FIndiceBusca);
  if LStatus = 0 then
    raise EPortalComunicacao.Create('tempo limite esgotado (roteiro)');
  Result.Status := LStatus;
  if LStatus = 200 then
    Result.Corpo := CorpoCarrinho;
end;

{ TTestesConversao }

procedure TTestesConversao.ArredondarMoeda_MeioParaCima;
begin
  Assert.AreEqual<Currency>(10.01, ArredondarMoeda(10.005));
  Assert.AreEqual<Currency>(10.00, ArredondarMoeda(10.0049));
  Assert.AreEqual<Currency>(0.13, ArredondarMoeda(0.125));
  Assert.AreEqual<Currency>(11510.81, ArredondarMoeda(11510.81));
end;

procedure TTestesConversao.ArredondarMoeda_Negativos;
begin
  Assert.AreEqual<Currency>(-10.01, ArredondarMoeda(-10.005));
  Assert.AreEqual<Currency>(-10.00, ArredondarMoeda(-10.0049));
end;

procedure TTestesConversao.JsonParaMoeda_PreservaODecimalDoTexto;
var
  LJson: TJSONObject;
begin
  LJson := TJSONObject.ParseJSONValue('{"a":10547.97,"b":0.1,"c":105.41,"d":3}') as TJSONObject;
  try
    Assert.AreEqual<Currency>(10547.97, JsonParaMoeda(LJson.GetValue('a')));
    Assert.AreEqual<Currency>(0.1, JsonParaMoeda(LJson.GetValue('b')));
    Assert.AreEqual<Currency>(105.41, JsonParaMoeda(LJson.GetValue('c')));
    Assert.AreEqual<Currency>(3, JsonParaMoeda(LJson.GetValue('d')));
  finally
    LJson.Free;
  end;
end;

procedure TTestesConversao.JsonParaMoeda_RecusaValorNaoNumerico;
var
  LJson: TJSONObject;
begin
  LJson := TJSONObject.ParseJSONValue('{"a":"10.00"}') as TJSONObject;
  try
    Assert.WillRaise(
      procedure
      begin
        JsonParaMoeda(LJson.GetValue('a'));
      end, EConvertError);
  finally
    LJson.Free;
  end;
end;

procedure TTestesConversao.LimitarTexto_CortaComReticencias;
var
  LTexto: string;
begin
  Assert.AreEqual('abc', LimitarTexto('abc', 10));
  LTexto := LimitarTexto(StringOfChar('x', 600), 500);
  Assert.AreEqual(500, Length(LTexto));
  Assert.IsTrue(LTexto.EndsWith('...'));
end;

procedure TTestesConversao.TextoEmUmaLinha_JuntaAsLinhas;
begin
  Assert.AreEqual('a | b | c | d', TextoEmUmaLinha('a'#13#10'b'#10'c'#13'd'));
end;

{ TTestesStatus }

procedure TTestesStatus.Codigos_IdaEVolta;
var
  LStatus: TStatusTentativa;
begin
  for LStatus := Low(TStatusTentativa) to High(TStatusTentativa) do
    Assert.AreEqual(Ord(LStatus), Ord(TStatusTentativa.DeCodigo(LStatus.Codigo)), LStatus.Codigo);
  Assert.AreEqual('ESTOQUE_INSUFICIENTE', stEstoqueInsuficiente.Codigo);
end;

procedure TTestesStatus.DeCodigo_RecusaCodigoDesconhecido;
begin
  Assert.WillRaise(
    procedure
    begin
      TStatusTentativa.DeCodigo('QUALQUER_COISA');
    end, EArgumentException);
end;

procedure TTestesStatus.PermiteReprocessar_SoFalhasERejeicoes;
begin
  Assert.IsFalse(stEmAndamento.PermiteReprocessar);
  Assert.IsFalse(stImportado.PermiteReprocessar);
  Assert.IsFalse(stJaImportado.PermiteReprocessar);
  Assert.IsTrue(stNaoEncontrado.PermiteReprocessar);
  Assert.IsTrue(stFalhaAutenticacao.PermiteReprocessar);
  Assert.IsTrue(stFalhaApi.PermiteReprocessar);
  Assert.IsTrue(stRejeitadoCadastro.PermiteReprocessar);
  Assert.IsTrue(stEstoqueInsuficiente.PermiteReprocessar);
  Assert.IsTrue(stFalhaGravacao.PermiteReprocessar);
end;

procedure TTestesStatus.ClienteAusente_LidoDaMensagem;
begin
  Assert.AreEqual(9999, ClienteAusenteDaMensagem(
    'Pedido 9103 rejeitado. Cliente do portal 9999 sem cadastro no SIG.'));
  Assert.AreEqual(0, ClienteAusenteDaMensagem(
    'Pedido 9101 rejeitado. Produto do portal 9999 sem cadastro no SIG.'));
end;

{ TTestesProtocoloPortal }

procedure TTestesProtocoloPortal.Setup;
begin
  FTransporte := TTransporteRoteiro.Create;
  FTransporteRef := FTransporte; // a interface mantém o objeto vivo
  FCliente := TPortalCliente.Create(FTransporteRef, 'usuario', 'senha');
end;

procedure TTestesProtocoloPortal.TearDown;
begin
  FreeAndNil(FCliente);
  FTransporteRef := nil;
  FTransporte := nil;
end;

procedure TTestesProtocoloPortal.Sucesso_LoginEBuscaComToken;
var
  R: TRetornoPortal;
begin
  R := FCliente.ConsultarPedido(1);
  Assert.AreEqual(Ord(rpSucesso), Ord(R.Resultado), R.Detalhe);
  Assert.AreEqual(2, FTransporte.Chamadas.Count, FTransporte.Chamadas.Text);
  Assert.AreEqual('POST /auth/login []', FTransporte.Chamadas[0]);
  Assert.AreEqual('GET /auth/carts/1 [acesso-1]', FTransporte.Chamadas[1]);
end;

procedure TTestesProtocoloPortal.Sucesso_LeItensComValoresExatos;
var
  R: TRetornoPortal;
begin
  R := FCliente.ConsultarPedido(1);
  Assert.AreEqual(1, R.Pedido.CodPortal);
  Assert.AreEqual(1, R.Pedido.ClienteCodPortal);
  Assert.AreEqual(2, Length(R.Pedido.Itens));
  Assert.AreEqual(162, R.Pedido.Itens[0].ProdutoCodPortal);
  Assert.AreEqual(4, R.Pedido.Itens[0].Quantidade);
  Assert.AreEqual<Currency>(29.99, R.Pedido.Itens[0].PrecoUnitario);
  Assert.AreEqual<Currency>(105.41, R.Pedido.Itens[0].TotalLiquido);
  Assert.AreEqual<Currency>(10547.97, R.Pedido.Itens[1].TotalLiquido);
end;

procedure TTestesProtocoloPortal.Sessao_ReaproveitadaEntreConsultas;
begin
  FCliente.ConsultarPedido(1);
  FCliente.ConsultarPedido(1);
  Assert.AreEqual(1, FTransporte.QuantidadeDe('POST /auth/login'), FTransporte.Chamadas.Text);
  Assert.AreEqual(2, FTransporte.QuantidadeDe('GET /auth/carts/1'));
end;

procedure TTestesProtocoloPortal.CA08a_401_RenovaERepeteUmaUnicaVez;
var
  R: TRetornoPortal;
begin
  FTransporte.Buscas := [401, 200];
  R := FCliente.ConsultarPedido(1);
  Assert.AreEqual(Ord(rpSucesso), Ord(R.Resultado), R.Detalhe);
  Assert.AreEqual(4, FTransporte.Chamadas.Count, FTransporte.Chamadas.Text);
  Assert.AreEqual('POST /auth/refresh []', FTransporte.Chamadas[2]);
  Assert.AreEqual('GET /auth/carts/1 [renovado-1]', FTransporte.Chamadas[3],
    'A repetição usa o token renovado');
end;

procedure TTestesProtocoloPortal.CA08b_401_RenovacaoRecusada;
var
  R: TRetornoPortal;
begin
  FTransporte.Buscas := [401];
  FTransporte.StatusRefresh := 401;
  R := FCliente.ConsultarPedido(1);
  Assert.AreEqual(Ord(rpFalhaAutenticacao), Ord(R.Resultado));
  Assert.IsTrue(R.Detalhe.Contains('/auth/refresh'), 'Informa a etapa: ' + R.Detalhe);
  Assert.AreEqual(1, FTransporte.QuantidadeDe('GET'), 'Sem nova busca após a renovação recusada');
end;

procedure TTestesProtocoloPortal.Repeticao_Com401_NaoTentaDeNovo;
var
  R: TRetornoPortal;
begin
  FTransporte.Buscas := [401, 401, 200];
  R := FCliente.ConsultarPedido(1);
  Assert.AreEqual(Ord(rpFalhaAutenticacao), Ord(R.Resultado));
  Assert.AreEqual(2, FTransporte.QuantidadeDe('GET'), 'Repete uma única vez');
  Assert.AreEqual(1, FTransporte.QuantidadeDe('POST /auth/refresh'));
end;

procedure TTestesProtocoloPortal.LoginRecusado;
var
  R: TRetornoPortal;
begin
  FTransporte.StatusLogin := 400;
  R := FCliente.ConsultarPedido(1);
  Assert.AreEqual(Ord(rpFalhaAutenticacao), Ord(R.Resultado));
  Assert.IsTrue(R.Detalhe.Contains('login'), R.Detalhe);
  Assert.AreEqual(0, FTransporte.QuantidadeDe('GET'));
end;

procedure TTestesProtocoloPortal.CA09a_404_NaoEncontrado;
var
  R: TRetornoPortal;
begin
  FTransporte.Buscas := [404];
  R := FCliente.ConsultarPedido(1);
  Assert.AreEqual(Ord(rpNaoEncontrado), Ord(R.Resultado));
end;

procedure TTestesProtocoloPortal.CA09b_503_FalhaApi;
var
  R: TRetornoPortal;
begin
  FTransporte.Buscas := [503];
  R := FCliente.ConsultarPedido(1);
  Assert.AreEqual(Ord(rpFalhaApi), Ord(R.Resultado));
  Assert.IsTrue(R.Detalhe.Contains('503'), R.Detalhe);
end;

procedure TTestesProtocoloPortal.SemResposta_FalhaApi;
var
  R: TRetornoPortal;
begin
  FTransporte.Buscas := [0];
  R := FCliente.ConsultarPedido(1);
  Assert.AreEqual(Ord(rpFalhaApi), Ord(R.Resultado));
  Assert.IsTrue(R.Detalhe.Contains('Falha de comunicação'), R.Detalhe);
end;

procedure TTestesProtocoloPortal.RespostaInvalida_FalhaApi;
var
  R: TRetornoPortal;
begin
  FTransporte.CorpoCarrinho := '<html>erro</html>';
  R := FCliente.ConsultarPedido(1);
  Assert.AreEqual(Ord(rpFalhaApi), Ord(R.Resultado));
  Assert.IsTrue(R.Detalhe.Contains('Resposta inválida'), R.Detalhe);
end;

procedure TTestesProtocoloPortal.PedidoDiferenteDoSolicitado_FalhaApi;
var
  R: TRetornoPortal;
begin
  R := FCliente.ConsultarPedido(2); // o roteiro devolve o carrinho 1
  Assert.AreEqual(Ord(rpFalhaApi), Ord(R.Resultado));
  Assert.IsTrue(R.Detalhe.Contains('recebido o pedido 1'), R.Detalhe);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesConversao);
  TDUnitX.RegisterTestFixture(TTestesStatus);
  TDUnitX.RegisterTestFixture(TTestesProtocoloPortal);

end.
