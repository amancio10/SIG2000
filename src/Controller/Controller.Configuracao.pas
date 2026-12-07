unit Controller.Configuracao;

{ Credenciais locais da instalação (banco e portal).

  As senhas não fazem parte do repositório: ficam no SIG2000.ini desta
  máquina, que o .gitignore exclui. Esta controller valida e grava o que o
  usuário informa na tela de configuração. }

interface

type
  TCredenciais = record
    BancoUsuario: string;
    BancoSenha: string;
    PortalUsuario: string;
    PortalSenha: string;
  end;

  TConfiguracaoController = class
  public
    function Pendente: Boolean;
    function Atuais: TCredenciais;
    function ArquivoIni: string;
    { Valida e grava no .ini local. Retorna False com a mensagem do problema. }
    function Salvar(const ACredenciais: TCredenciais; out AMensagem: string): Boolean;
  end;

implementation

uses
  System.SysUtils, Model.Config;

{ TConfiguracaoController }

function TConfiguracaoController.Pendente: Boolean;
begin
  Result := TConfig.Instancia.SenhasPendentes;
end;

function TConfiguracaoController.Atuais: TCredenciais;
begin
  Result.BancoUsuario := TConfig.Instancia.BancoUsuario;
  Result.BancoSenha := TConfig.Instancia.BancoSenha;
  Result.PortalUsuario := TConfig.Instancia.PortalUsuario;
  Result.PortalSenha := TConfig.Instancia.PortalSenha;
end;

function TConfiguracaoController.ArquivoIni: string;
begin
  Result := TConfig.Instancia.ArquivoIni;
end;

function TConfiguracaoController.Salvar(const ACredenciais: TCredenciais;
  out AMensagem: string): Boolean;
begin
  Result := False;
  if Trim(ACredenciais.BancoUsuario) = '' then
    AMensagem := 'Informe o usuário do banco Firebird.'
  else if ACredenciais.BancoSenha = '' then
    AMensagem := 'Informe a senha do banco Firebird.'
  else if Trim(ACredenciais.PortalUsuario) = '' then
    AMensagem := 'Informe o usuário do portal.'
  else if ACredenciais.PortalSenha = '' then
    AMensagem := 'Informe a senha do portal.'
  else
  begin
    try
      TConfig.Instancia.SalvarCredenciais(Trim(ACredenciais.BancoUsuario), ACredenciais.BancoSenha,
        Trim(ACredenciais.PortalUsuario), ACredenciais.PortalSenha);
      AMensagem := 'Credenciais gravadas em ' + TConfig.Instancia.ArquivoIni + '.';
      Result := True;
    except
      on E: Exception do
        AMensagem := 'Não foi possível gravar a configuração: ' + E.Message;
    end;
  end;
end;

end.
