unit Model.Config;

{ Configuração lida de SIG2000.ini, na mesma pasta do executável.
  Se o arquivo não existir, ele é criado com valores padrão.

  Senhas (banco e portal) não têm valor padrão no código e o .ini fica fora do
  repositório (.gitignore): cada instalação as configura localmente, pela tela
  de configuração exibida ao abrir a aplicação (SenhasPendentes/SalvarCredenciais).
  Os tokens de sessão do portal só existem em memória. }

interface

uses
  System.SysUtils, System.IniFiles;

type
  TConfig = class
  strict private
    class var FInstancia: TConfig;
  private
    FArquivoIni: string;
    FBancoServidor: string;
    FBancoPorta: Integer;
    FBancoArquivo: string;
    FBancoUsuario: string;
    FBancoSenha: string;
    FBancoCharset: string;
    FBancoBibliotecaCliente: string;
    FBancoLockTimeoutSeg: Integer;
    FPortalUrlBase: string;
    FPortalUsuario: string;
    FPortalSenha: string;
    FPortalTimeoutMs: Integer;
    FSimulacaoAtiva: Boolean;
    FSimulacaoPastas: TArray<string>;
    FAtrasoAntesCommitMs: Integer;
    procedure Carregar;
    function CaminhoAbsoluto(const ACaminho: string): string;
  public
    constructor Create(const AArquivoIni: string);
    class function Instancia: TConfig;
    class destructor Destroy;

    property ArquivoIni: string read FArquivoIni;
    property BancoServidor: string read FBancoServidor;
    property BancoPorta: Integer read FBancoPorta;
    property BancoArquivo: string read FBancoArquivo;
    property BancoUsuario: string read FBancoUsuario;
    property BancoSenha: string read FBancoSenha;
    property BancoCharset: string read FBancoCharset;
    property BancoBibliotecaCliente: string read FBancoBibliotecaCliente;
    property BancoLockTimeoutSeg: Integer read FBancoLockTimeoutSeg;
    property PortalUrlBase: string read FPortalUrlBase;
    property PortalUsuario: string read FPortalUsuario;
    property PortalSenha: string read FPortalSenha;
    property PortalTimeoutMs: Integer read FPortalTimeoutMs;
    property SimulacaoAtiva: Boolean read FSimulacaoAtiva;
    { Pastas de cenários simulados (chave Pasta, separadas por ";"), na ordem de busca. }
    property SimulacaoPastas: TArray<string> read FSimulacaoPastas;
    { Gravável para que o roteiro automatizado de testes force a sobreposição
      de transações nos cenários de concorrência. }
    property AtrasoAntesCommitMs: Integer read FAtrasoAntesCommitMs write FAtrasoAntesCommitMs;

    { Alguma senha (banco ou portal) ainda não foi configurada nesta instalação. }
    function SenhasPendentes: Boolean;
    { Grava usuários e senhas no .ini local e atualiza a configuração em memória. }
    procedure SalvarCredenciais(const ABancoUsuario, ABancoSenha, APortalUsuario,
      APortalSenha: string);
  end;

implementation

uses
  System.IOUtils;

const
  SEC_BANCO = 'Banco';
  SEC_PORTAL = 'Portal';
  SEC_SIMULACAO = 'Simulacao';
  SEC_TESTES = 'Testes';

{ TConfig }

constructor TConfig.Create(const AArquivoIni: string);
begin
  inherited Create;
  FArquivoIni := AArquivoIni;
  Carregar;
end;

class function TConfig.Instancia: TConfig;
begin
  if FInstancia = nil then
    FInstancia := TConfig.Create(ChangeFileExt(ParamStr(0), '.ini'));
  Result := FInstancia;
end;

class destructor TConfig.Destroy;
begin
  FreeAndNil(FInstancia);
end;

function TConfig.CaminhoAbsoluto(const ACaminho: string): string;
begin
  if (ACaminho = '') or TPath.IsPathRooted(ACaminho) then
    Result := ACaminho
  else
    Result := ExpandFileName(TPath.Combine(ExtractFilePath(FArquivoIni), ACaminho));
end;

procedure TConfig.Carregar;
var
  LIni: TMemIniFile;
  LCriarPadrao: Boolean;
  LPasta: string;
begin
  LCriarPadrao := not FileExists(FArquivoIni);
  LIni := TMemIniFile.Create(FArquivoIni, TEncoding.UTF8);
  try
    if LCriarPadrao then
    begin
      LIni.WriteString(SEC_BANCO, 'Servidor', 'localhost');
      LIni.WriteInteger(SEC_BANCO, 'Porta', 3050);
      LIni.WriteString(SEC_BANCO, 'Arquivo', '..\banco\SIG2000.FDB');
      LIni.WriteString(SEC_BANCO, 'Usuario', 'SYSDBA');
      LIni.WriteString(SEC_BANCO, 'Senha', '');
      LIni.WriteString(SEC_BANCO, 'Charset', 'WIN1252');
      LIni.WriteString(SEC_BANCO, 'BibliotecaCliente', 'fbclient.dll');
      LIni.WriteInteger(SEC_BANCO, 'LockTimeoutSeg', 30);
      LIni.WriteString(SEC_PORTAL, 'UrlBase', 'https://dummyjson.com');
      LIni.WriteString(SEC_PORTAL, 'Usuario', 'emilys');
      LIni.WriteString(SEC_PORTAL, 'Senha', '');
      LIni.WriteInteger(SEC_PORTAL, 'TimeoutMs', 15000);
      LIni.WriteBool(SEC_SIMULACAO, 'Ativa', True);
      LIni.WriteString(SEC_SIMULACAO, 'Pasta', 'simulacao');
      LIni.WriteInteger(SEC_TESTES, 'AtrasoAntesCommitMs', 0);
      LIni.UpdateFile;
    end;

    FBancoServidor := LIni.ReadString(SEC_BANCO, 'Servidor', 'localhost');
    FBancoPorta := LIni.ReadInteger(SEC_BANCO, 'Porta', 3050);
    FBancoArquivo := CaminhoAbsoluto(LIni.ReadString(SEC_BANCO, 'Arquivo', '..\banco\SIG2000.FDB'));
    FBancoUsuario := LIni.ReadString(SEC_BANCO, 'Usuario', 'SYSDBA');
    FBancoSenha := LIni.ReadString(SEC_BANCO, 'Senha', '');
    FBancoCharset := LIni.ReadString(SEC_BANCO, 'Charset', 'WIN1252');
    FBancoBibliotecaCliente := CaminhoAbsoluto(LIni.ReadString(SEC_BANCO, 'BibliotecaCliente', 'fbclient.dll'));
    FBancoLockTimeoutSeg := LIni.ReadInteger(SEC_BANCO, 'LockTimeoutSeg', 30);

    FPortalUrlBase := LIni.ReadString(SEC_PORTAL, 'UrlBase', 'https://dummyjson.com');
    while FPortalUrlBase.EndsWith('/') do
      FPortalUrlBase := FPortalUrlBase.Substring(0, FPortalUrlBase.Length - 1);
    FPortalUsuario := LIni.ReadString(SEC_PORTAL, 'Usuario', 'emilys');
    FPortalSenha := LIni.ReadString(SEC_PORTAL, 'Senha', '');
    FPortalTimeoutMs := LIni.ReadInteger(SEC_PORTAL, 'TimeoutMs', 15000);

    FSimulacaoAtiva := LIni.ReadBool(SEC_SIMULACAO, 'Ativa', True);
    FSimulacaoPastas := [];
    for LPasta in LIni.ReadString(SEC_SIMULACAO, 'Pasta', 'simulacao').Split([';']) do
      if Trim(LPasta) <> '' then
        FSimulacaoPastas := FSimulacaoPastas + [CaminhoAbsoluto(Trim(LPasta))];

    FAtrasoAntesCommitMs := LIni.ReadInteger(SEC_TESTES, 'AtrasoAntesCommitMs', 0);
  finally
    LIni.Free;
  end;
end;

function TConfig.SenhasPendentes: Boolean;
begin
  Result := (FBancoSenha = '') or (FPortalSenha = '');
end;

procedure TConfig.SalvarCredenciais(const ABancoUsuario, ABancoSenha, APortalUsuario,
  APortalSenha: string);
var
  LIni: TMemIniFile;
begin
  LIni := TMemIniFile.Create(FArquivoIni, TEncoding.UTF8);
  try
    LIni.WriteString(SEC_BANCO, 'Usuario', ABancoUsuario);
    LIni.WriteString(SEC_BANCO, 'Senha', ABancoSenha);
    LIni.WriteString(SEC_PORTAL, 'Usuario', APortalUsuario);
    LIni.WriteString(SEC_PORTAL, 'Senha', APortalSenha);
    LIni.UpdateFile;
  finally
    LIni.Free;
  end;
  FBancoUsuario := ABancoUsuario;
  FBancoSenha := ABancoSenha;
  FPortalUsuario := APortalUsuario;
  FPortalSenha := APortalSenha;
end;

end.
