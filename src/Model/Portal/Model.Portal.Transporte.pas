unit Model.Portal.Transporte;

{ Camada de transporte HTTP do portal. O cliente do portal (Model.Portal.Cliente)
  depende apenas da interface IPortalTransporte, o que permite trocar a chamada
  real à DummyJSON por respostas simuladas sem alterar a rotina de importação. }

interface

uses
  System.SysUtils, System.JSON;

type
  TRespostaHttp = record
    Status: Integer;
    Corpo: string;
  end;

  { Falha de comunicação: timeout, DNS, conexão recusada etc. }
  EPortalComunicacao = class(Exception);

  IPortalTransporte = interface
    ['{6B0B7E64-2E0B-4C7A-9C1B-2D7B5E3A9F10}']
    function Executar(const AMetodo, ARota, ACorpoJson, ATokenBearer: string): TRespostaHttp;
  end;

  { Transporte real, via System.Net.HttpClient (nativo do Delphi). }
  THttpTransporte = class(TInterfacedObject, IPortalTransporte)
  private
    FUrlBase: string;
    FTimeoutMs: Integer;
  public
    constructor Create(const AUrlBase: string; const ATimeoutMs: Integer);
    function Executar(const AMetodo, ARota, ACorpoJson, ATokenBearer: string): TRespostaHttp;
  end;

  { Transporte simulado a partir de um arquivo de cenário JSON:
      "login":    status do POST /auth/login       (padrão 200)
      "refresh":  status do POST /auth/refresh     (padrão 200)
      "busca":    sequência de status para GET /auth/carts/<id>, um por chamada;
                  o último se repete. Aceita "timeout" para simular falha de rede.
      "carrinho": corpo devolvido quando a busca retorna 200.
    Cada instância representa uma sessão nova (uma tentativa de importação). }
  TSimuladoTransporte = class(TInterfacedObject, IPortalTransporte)
  private
    FCenario: TJSONObject;
    FIndiceBusca: Integer;
    FTokenValido: string;
    FContadorToken: Integer;
    function StatusDe(const AChave: string; const APadrao: Integer): Integer;
    function NovoToken: string;
    function CorpoTokens: string;
  public
    constructor Create(const AArquivoCenario: string);
    destructor Destroy; override;
    function Executar(const AMetodo, ARota, ACorpoJson, ATokenBearer: string): TRespostaHttp;
  end;

implementation

uses
  System.Classes, System.IOUtils, System.Net.HttpClient, System.Net.URLClient,
  System.NetConsts, System.Generics.Collections;

{ THttpTransporte }

constructor THttpTransporte.Create(const AUrlBase: string; const ATimeoutMs: Integer);
begin
  inherited Create;
  FUrlBase := AUrlBase;
  FTimeoutMs := ATimeoutMs;
end;

function THttpTransporte.Executar(const AMetodo, ARota, ACorpoJson,
  ATokenBearer: string): TRespostaHttp;
var
  LCliente: THTTPClient;
  LCorpo: TStringStream;
  LResposta: IHTTPResponse;
  LHeaders: TArray<TNameValuePair>;
begin
  LCliente := THTTPClient.Create;
  LCorpo := nil;
  try
    LCliente.ConnectionTimeout := FTimeoutMs;
    LCliente.ResponseTimeout := FTimeoutMs;
    LCliente.SendTimeout := FTimeoutMs;
    LCliente.Accept := 'application/json';
    LCliente.ContentType := 'application/json';

    LHeaders := [];
    if ATokenBearer <> '' then
      LHeaders := [TNameValuePair.Create('Authorization', 'Bearer ' + ATokenBearer)];

    try
      if SameText(AMetodo, 'POST') then
      begin
        LCorpo := TStringStream.Create(ACorpoJson, TEncoding.UTF8);
        LResposta := LCliente.Post(FUrlBase + ARota, LCorpo, nil, LHeaders);
      end
      else
        LResposta := LCliente.Get(FUrlBase + ARota, nil, LHeaders);
    except
      on E: ENetException do
        raise EPortalComunicacao.Create(E.Message);
    end;

    Result.Status := LResposta.StatusCode;
    Result.Corpo := LResposta.ContentAsString(TEncoding.UTF8);
  finally
    LCorpo.Free;
    LCliente.Free;
  end;
end;

{ TSimuladoTransporte }

constructor TSimuladoTransporte.Create(const AArquivoCenario: string);
var
  LValor: TJSONValue;
begin
  inherited Create;
  LValor := TJSONObject.ParseJSONValue(TFile.ReadAllText(AArquivoCenario, TEncoding.UTF8));
  if not (LValor is TJSONObject) then
  begin
    LValor.Free;
    raise EPortalComunicacao.CreateFmt('Cenário simulado inválido: %s',
      [ExtractFileName(AArquivoCenario)]);
  end;
  FCenario := TJSONObject(LValor);
end;

destructor TSimuladoTransporte.Destroy;
begin
  FCenario.Free;
  inherited;
end;

function TSimuladoTransporte.StatusDe(const AChave: string; const APadrao: Integer): Integer;
begin
  Result := FCenario.GetValue<Integer>(AChave, APadrao);
end;

function TSimuladoTransporte.NovoToken: string;
begin
  Inc(FContadorToken);
  FTokenValido := 'token-simulado-' + FContadorToken.ToString;
  Result := FTokenValido;
end;

function TSimuladoTransporte.CorpoTokens: string;
var
  LObj: TJSONObject;
begin
  LObj := TJSONObject.Create;
  try
    LObj.AddPair('accessToken', NovoToken);
    LObj.AddPair('refreshToken', 'refresh-simulado-' + FContadorToken.ToString);
    Result := LObj.ToJSON;
  finally
    LObj.Free;
  end;
end;

function TSimuladoTransporte.Executar(const AMetodo, ARota, ACorpoJson,
  ATokenBearer: string): TRespostaHttp;
var
  LSequencia: TJSONArray;
  LPasso: TJSONValue;
  LCarrinho: TJSONValue;
begin
  Result.Corpo := '{"message":"simulado"}';

  if ARota = '/auth/login' then
  begin
    Result.Status := StatusDe('login', 200);
    if Result.Status = 200 then
      Result.Corpo := CorpoTokens
    else
      Result.Corpo := '{"message":"Invalid credentials"}';
    Exit;
  end;

  if ARota = '/auth/refresh' then
  begin
    Result.Status := StatusDe('refresh', 200);
    if Result.Status = 200 then
      Result.Corpo := CorpoTokens
    else
      Result.Corpo := '{"message":"Invalid refresh token"}';
    Exit;
  end;

  if ARota.StartsWith('/auth/carts/') then
  begin
    Result.Status := 200;
    LSequencia := FCenario.GetValue('busca') as TJSONArray;
    if (LSequencia <> nil) and (LSequencia.Count > 0) then
    begin
      if FIndiceBusca < LSequencia.Count then
        LPasso := LSequencia.Items[FIndiceBusca]
      else
        LPasso := LSequencia.Items[LSequencia.Count - 1];
      Inc(FIndiceBusca);
      if SameText(LPasso.Value, 'timeout') then
        raise EPortalComunicacao.Create('Tempo limite de resposta esgotado (simulado).');
      Result.Status := StrToIntDef(LPasso.Value, 500);
    end;

    if (Result.Status = 200) and (ATokenBearer <> FTokenValido) then
      Result.Status := 401;

    case Result.Status of
      200:
        begin
          LCarrinho := FCenario.GetValue('carrinho');
          if LCarrinho <> nil then
            Result.Corpo := LCarrinho.ToJSON
          else
            Result.Corpo := '';
        end;
      401: Result.Corpo := '{"message":"Token Expired!"}';
      404: Result.Corpo := '{"message":"Cart not found"}';
    else
      Result.Corpo := '{"message":"Service Unavailable"}';
    end;
    Exit;
  end;

  Result.Status := 404;
end;

end.
