unit Model.Portal.Cliente;

{ Cliente da API do portal B2B (DummyJSON).

  Fluxo de ConsultarPedido:
    1. Se não houver sessão, POST /auth/login.
    2. GET /auth/carts/<id> com Authorization: Bearer <accessToken>.
    3. Se 401: POST /auth/refresh com o refreshToken, atualiza os tokens e
       repete a consulta UMA vez. Se a renovação falhar ou a repetição receber
       outro 401, o resultado é falha de autenticação.

  Os tokens ficam apenas em memória (nunca em disco ou no banco). }

interface

uses
  System.SysUtils, System.SyncObjs, System.JSON,
  Model.Entidades, Model.Portal.Transporte;

type
  TResultadoPortal = (rpSucesso, rpNaoEncontrado, rpFalhaAutenticacao, rpFalhaApi);

  TRetornoPortal = record
    Resultado: TResultadoPortal;
    Pedido: TPortalPedido;
    Detalhe: string;     // causa da falha, para a mensagem ao usuário
    Simulado: Boolean;
  end;

  TPortalCliente = class
  private
    FTransporte: IPortalTransporte;
    FUsuario: string;
    FSenha: string;
    FAccessToken: string;
    FRefreshToken: string;
    function LerTokens(const ACorpo: string): Boolean;
    function Autenticar(out ADetalhe: string): Boolean;
    function Renovar(out ADetalhe: string): Boolean;
    function Buscar(const AId: Integer): TRespostaHttp;
    function InterpretarPedido(const ACorpo: string; const AIdEsperado: Integer;
      out APedido: TPortalPedido; out ADetalhe: string): Boolean;
  public
    constructor Create(ATransporte: IPortalTransporte; const AUsuario, ASenha: string);
    function ConsultarPedido(const AId: Integer): TRetornoPortal;
  end;

  { Ponto de entrada usado pela importação. Mantém a sessão real do portal e,
    quando a simulação está ativa e existe um cenário para o número consultado
    (simulacao\pedido_<id>.json), usa uma sessão simulada nova para a tentativa. }
  TPortalServico = class
  strict private
    class var FInstancia: TPortalServico;
  private
    FClienteReal: TPortalCliente;
    FTrava: TCriticalSection;
    function ArquivoCenario(const AId: Integer): string;
  public
    constructor Create;
    destructor Destroy; override;
    class function Instancia: TPortalServico;
    class destructor Destroy;
    function ConsultarPedido(const AId: Integer): TRetornoPortal;
    function PossuiCenarioSimulado(const AId: Integer): Boolean;
  end;

implementation

uses
  System.IOUtils, System.Generics.Collections, Model.Config, Model.Utils;

function DescreverHttp(const AResposta: TRespostaHttp): string;
var
  LJson: TJSONValue;
  LMensagem: string;
begin
  Result := 'HTTP ' + AResposta.Status.ToString;
  LJson := TJSONObject.ParseJSONValue(AResposta.Corpo);
  try
    if (LJson is TJSONObject) and TJSONObject(LJson).TryGetValue<string>('message', LMensagem) then
      Result := Result + ' - ' + LMensagem;
  finally
    LJson.Free;
  end;
end;

{ TPortalCliente }

constructor TPortalCliente.Create(ATransporte: IPortalTransporte;
  const AUsuario, ASenha: string);
begin
  inherited Create;
  FTransporte := ATransporte;
  FUsuario := AUsuario;
  FSenha := ASenha;
end;

function TPortalCliente.LerTokens(const ACorpo: string): Boolean;
var
  LJson: TJSONValue;
  LAccess, LRefresh: string;
begin
  Result := False;
  LJson := TJSONObject.ParseJSONValue(ACorpo);
  try
    if not (LJson is TJSONObject) then
      Exit;
    if not TJSONObject(LJson).TryGetValue<string>('accessToken', LAccess) then
      TJSONObject(LJson).TryGetValue<string>('token', LAccess); // versões antigas da API
    TJSONObject(LJson).TryGetValue<string>('refreshToken', LRefresh);
    Result := LAccess <> '';
    if Result then
    begin
      FAccessToken := LAccess;
      if LRefresh <> '' then
        FRefreshToken := LRefresh;
    end;
  finally
    LJson.Free;
  end;
end;

function TPortalCliente.Autenticar(out ADetalhe: string): Boolean;
var
  LCorpo: TJSONObject;
  LResposta: TRespostaHttp;
begin
  FAccessToken := '';
  FRefreshToken := '';
  LCorpo := TJSONObject.Create;
  try
    LCorpo.AddPair('username', FUsuario);
    LCorpo.AddPair('password', FSenha);
    LResposta := FTransporte.Executar('POST', '/auth/login', LCorpo.ToJSON, '');
  finally
    LCorpo.Free;
  end;

  Result := (LResposta.Status = 200) and LerTokens(LResposta.Corpo);
  if not Result then
    ADetalhe := 'Etapa: login (POST /auth/login). ' + DescreverHttp(LResposta) + '.';
end;

function TPortalCliente.Renovar(out ADetalhe: string): Boolean;
var
  LCorpo: TJSONObject;
  LResposta: TRespostaHttp;
begin
  if FRefreshToken = '' then
  begin
    ADetalhe := 'Etapa: renovação da sessão (POST /auth/refresh). Não há refreshToken disponível.';
    Exit(False);
  end;

  LCorpo := TJSONObject.Create;
  try
    LCorpo.AddPair('refreshToken', FRefreshToken);
    LResposta := FTransporte.Executar('POST', '/auth/refresh', LCorpo.ToJSON, '');
  finally
    LCorpo.Free;
  end;

  Result := (LResposta.Status = 200) and LerTokens(LResposta.Corpo);
  if not Result then
  begin
    FAccessToken := '';
    FRefreshToken := '';
    ADetalhe := 'Etapa: renovação da sessão (POST /auth/refresh). ' +
      DescreverHttp(LResposta) + '.';
  end;
end;

function TPortalCliente.Buscar(const AId: Integer): TRespostaHttp;
begin
  Result := FTransporte.Executar('GET', '/auth/carts/' + AId.ToString, '', FAccessToken);
end;

function TPortalCliente.InterpretarPedido(const ACorpo: string; const AIdEsperado: Integer;
  out APedido: TPortalPedido; out ADetalhe: string): Boolean;
var
  LJson: TJSONValue;
  LObj, LProd: TJSONObject;
  LProdutos: TJSONArray;
  I: Integer;
  LItem: TPortalItem;
begin
  Result := False;
  LJson := TJSONObject.ParseJSONValue(ACorpo);
  try
    if not (LJson is TJSONObject) then
    begin
      ADetalhe := 'Resposta inválida: o corpo não é um objeto JSON.';
      Exit;
    end;
    LObj := TJSONObject(LJson);
    try
      APedido.CodPortal := LObj.GetValue<Integer>('id');
      APedido.ClienteCodPortal := LObj.GetValue<Integer>('userId');
      LProdutos := LObj.GetValue<TJSONArray>('products');
      SetLength(APedido.Itens, LProdutos.Count);
      for I := 0 to LProdutos.Count - 1 do
      begin
        LProd := LProdutos.Items[I] as TJSONObject;
        LItem.ProdutoCodPortal := LProd.GetValue<Integer>('id');
        LItem.Quantidade := LProd.GetValue<Integer>('quantity');
        LItem.PrecoUnitario := ArredondarMoeda(JsonParaMoeda(LProd.GetValue('price')));
        LItem.TotalLiquido := ArredondarMoeda(JsonParaMoeda(LProd.GetValue('discountedTotal')));
        if LItem.Quantidade <= 0 then
        begin
          ADetalhe := Format('Resposta inválida: quantidade %d no produto %d.',
            [LItem.Quantidade, LItem.ProdutoCodPortal]);
          Exit;
        end;
        APedido.Itens[I] := LItem;
      end;
    except
      on E: Exception do
      begin
        ADetalhe := 'Resposta inválida: campos esperados ausentes ou com tipo incorreto (' +
          E.Message + ').';
        Exit;
      end;
    end;

    if APedido.CodPortal <> AIdEsperado then
      ADetalhe := Format('Resposta inválida: solicitado o pedido %d, recebido o pedido %d.',
        [AIdEsperado, APedido.CodPortal])
    else if Length(APedido.Itens) = 0 then
      ADetalhe := 'Resposta inválida: o pedido não contém produtos.'
    else
      Result := True;
  finally
    LJson.Free;
  end;
end;

function TPortalCliente.ConsultarPedido(const AId: Integer): TRetornoPortal;
var
  LResposta: TRespostaHttp;
  LDetalhe: string;
begin
  Result := Default(TRetornoPortal);
  try
    if FAccessToken = '' then
      if not Autenticar(LDetalhe) then
      begin
        Result.Resultado := rpFalhaAutenticacao;
        Result.Detalhe := LDetalhe;
        Exit;
      end;

    LResposta := Buscar(AId);

    if LResposta.Status = 401 then
    begin
      if not Renovar(LDetalhe) then
      begin
        Result.Resultado := rpFalhaAutenticacao;
        Result.Detalhe := 'A consulta retornou 401. ' + LDetalhe;
        Exit;
      end;
      LResposta := Buscar(AId); // repete uma única vez
      if LResposta.Status = 401 then
      begin
        FAccessToken := '';
        Result.Resultado := rpFalhaAutenticacao;
        Result.Detalhe := 'Etapa: consulta repetida após renovar a sessão. ' +
          DescreverHttp(LResposta) + '.';
        Exit;
      end;
    end;

    case LResposta.Status of
      200:
        if InterpretarPedido(LResposta.Corpo, AId, Result.Pedido, LDetalhe) then
          Result.Resultado := rpSucesso
        else
        begin
          Result.Resultado := rpFalhaApi;
          Result.Detalhe := LDetalhe;
        end;
      404:
        begin
          Result.Resultado := rpNaoEncontrado;
          Result.Detalhe := DescreverHttp(LResposta) + '.';
        end;
    else
      Result.Resultado := rpFalhaApi;
      Result.Detalhe := DescreverHttp(LResposta) + '.';
    end;
  except
    on E: EPortalComunicacao do
    begin
      Result.Resultado := rpFalhaApi;
      Result.Detalhe := 'Falha de comunicação: ' + E.Message;
    end;
  end;
end;

{ TPortalServico }

constructor TPortalServico.Create;
var
  LCfg: TConfig;
begin
  inherited Create;
  LCfg := TConfig.Instancia;
  FTrava := TCriticalSection.Create;
  FClienteReal := TPortalCliente.Create(
    THttpTransporte.Create(LCfg.PortalUrlBase, LCfg.PortalTimeoutMs),
    LCfg.PortalUsuario, LCfg.PortalSenha);
end;

destructor TPortalServico.Destroy;
begin
  FClienteReal.Free;
  FTrava.Free;
  inherited;
end;

class function TPortalServico.Instancia: TPortalServico;
begin
  if FInstancia = nil then
    FInstancia := TPortalServico.Create;
  Result := FInstancia;
end;

class destructor TPortalServico.Destroy;
begin
  FreeAndNil(FInstancia);
end;

function TPortalServico.ArquivoCenario(const AId: Integer): string;
var
  LPasta, LArquivo: string;
begin
  // Primeira pasta configurada que tiver o cenário deste pedido.
  Result := '';
  for LPasta in TConfig.Instancia.SimulacaoPastas do
  begin
    LArquivo := TPath.Combine(LPasta, Format('pedido_%d.json', [AId]));
    if FileExists(LArquivo) then
      Exit(LArquivo);
  end;
end;

function TPortalServico.PossuiCenarioSimulado(const AId: Integer): Boolean;
begin
  Result := TConfig.Instancia.SimulacaoAtiva and (ArquivoCenario(AId) <> '');
end;

function TPortalServico.ConsultarPedido(const AId: Integer): TRetornoPortal;
var
  LSimulado: TPortalCliente;
begin
  if PossuiCenarioSimulado(AId) then
  begin
    try
      LSimulado := TPortalCliente.Create(TSimuladoTransporte.Create(ArquivoCenario(AId)),
        'simulado', 'simulado');
      try
        Result := LSimulado.ConsultarPedido(AId);
      finally
        LSimulado.Free;
      end;
    except
      on E: Exception do
      begin
        Result := Default(TRetornoPortal);
        Result.Resultado := rpFalhaApi;
        Result.Detalhe := 'Cenário simulado inválido: ' + E.Message;
      end;
    end;
    Result.Simulado := True;
    Exit;
  end;

  FTrava.Enter;
  try
    Result := FClienteReal.ConsultarPedido(AId);
  finally
    FTrava.Leave;
  end;
end;

end.
