program SIG2000;

uses
  Vcl.Forms,
  Winapi.Windows,
  System.SysUtils,
  Model.Entidades in 'Model\Model.Entidades.pas',
  Model.Utils in 'Model\Model.Utils.pas',
  Model.Config in 'Model\Model.Config.pas',
  Model.Conexao in 'Model\Model.Conexao.pas' {dmConexao: TDataModule},
  Model.DAO.Cliente in 'Model\DAO\Model.DAO.Cliente.pas',
  Model.DAO.Estoque in 'Model\DAO\Model.DAO.Estoque.pas',
  Model.DAO.Pedido in 'Model\DAO\Model.DAO.Pedido.pas',
  Model.DAO.Tentativa in 'Model\DAO\Model.DAO.Tentativa.pas',
  Model.Portal.Transporte in 'Model\Portal\Model.Portal.Transporte.pas',
  Model.Portal.Cliente in 'Model\Portal\Model.Portal.Cliente.pas',
  Model.Servico.Importacao in 'Model\Servico\Model.Servico.Importacao.pas',
  Model.Servico.Estoque in 'Model\Servico\Model.Servico.Estoque.pas',
  Model.Servico.Cliente in 'Model\Servico\Model.Servico.Cliente.pas',
  Controller.Importacao in 'Controller\Controller.Importacao.pas',
  Controller.Cliente in 'Controller\Controller.Cliente.pas',
  Controller.Estoque in 'Controller\Controller.Estoque.pas',
  Controller.Configuracao in 'Controller\Controller.Configuracao.pas',
  View.Principal in 'View\View.Principal.pas' {frmPrincipal},
  View.ClienteCadastro in 'View\View.ClienteCadastro.pas' {frmClienteCadastro},
  View.AjusteEstoque in 'View\View.AjusteEstoque.pas' {frmAjusteEstoque},
  View.Configuracao in 'View\View.Configuracao.pas' {frmConfiguracao};

{$R *.res}

{ Senhas não vêm no repositório: na primeira execução (ou se faltar alguma),
  o usuário as informa e elas ficam só no SIG2000.ini desta máquina. }
function ConfigurarCredenciais: Boolean;
begin
  Result := not TConfig.Instancia.SenhasPendentes or TfrmConfiguracao.Executar(
    'Informe as senhas do banco Firebird e do portal para concluir a configuração.');
end;

{ Conecta; em caso de falha, permite revisar as credenciais e tentar de novo. }
function ConectarBanco: Boolean;
begin
  Result := False;
  repeat
    try
      dmConexao.Conectar;
      Exit(True);
    except
      on E: Exception do
      begin
        if Application.MessageBox(PChar(
          'Não foi possível conectar ao banco Firebird.' + sLineBreak + sLineBreak +
          'Banco: ' + dmConexao.DescricaoBanco + sLineBreak +
          'Configuração: ' + TConfig.Instancia.ArquivoIni + sLineBreak + sLineBreak +
          E.Message + sLineBreak + sLineBreak +
          'Deseja revisar as credenciais e tentar novamente?'), 'SIG 2000',
          MB_YESNO or MB_ICONERROR) <> IDYES then
          Exit;
        if not TfrmConfiguracao.Executar('A conexão com o banco falhou. Confira o usuário e a senha.') then
          Exit;
        dmConexao.AplicarConfiguracao;
      end;
    end;
  until False;
end;

begin
  {$IFDEF DEBUG}
  ReportMemoryLeaksOnShutdown := True;
  {$ENDIF}
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'SIG 2000 - Importação de pedidos';
  if not ConfigurarCredenciais then
    Exit;
  Application.CreateForm(TdmConexao, dmConexao);
  if ConectarBanco then
  begin
    Application.CreateForm(TfrmPrincipal, frmPrincipal);
    Application.Run;
  end;
end.
