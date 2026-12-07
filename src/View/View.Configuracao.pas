unit View.Configuracao;

{ Configuração local das credenciais (banco Firebird e portal).

  Aberta ao iniciar a aplicação quando alguma senha ainda não foi informada
  nesta máquina, ou quando a conexão com o banco falha. As senhas ficam apenas
  no SIG2000.ini local, fora do repositório. }

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, System.UITypes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  Controller.Configuracao;

type
  TfrmConfiguracao = class(TForm)
    lblTitulo: TLabel;
    lblOrientacao: TLabel;
    grpBanco: TGroupBox;
    lblBancoUsuario: TLabel;
    edtBancoUsuario: TEdit;
    lblBancoSenha: TLabel;
    edtBancoSenha: TEdit;
    grpPortal: TGroupBox;
    lblPortalUsuario: TLabel;
    edtPortalUsuario: TEdit;
    lblPortalSenha: TLabel;
    edtPortalSenha: TEdit;
    lblMensagem: TLabel;
    btnSalvar: TButton;
    btnCancelar: TButton;
    procedure btnSalvarClick(Sender: TObject);
  private
    FController: TConfiguracaoController;
  public
    { Abre a tela. AMotivo explica por que ela foi aberta. True = gravou. }
    class function Executar(const AMotivo: string): Boolean;
  end;

implementation

{$R *.dfm}

class function TfrmConfiguracao.Executar(const AMotivo: string): Boolean;
var
  LForm: TfrmConfiguracao;
  LAtuais: TCredenciais;
begin
  LForm := TfrmConfiguracao.Create(nil);
  try
    LForm.FController := TConfiguracaoController.Create;
    try
      LAtuais := LForm.FController.Atuais;
      LForm.edtBancoUsuario.Text := LAtuais.BancoUsuario;
      LForm.edtBancoSenha.Text := LAtuais.BancoSenha;
      LForm.edtPortalUsuario.Text := LAtuais.PortalUsuario;
      LForm.edtPortalSenha.Text := LAtuais.PortalSenha;
      LForm.lblOrientacao.Caption := AMotivo + sLineBreak +
        'As senhas ficam somente neste computador, em ' + LForm.FController.ArquivoIni +
        ' (fora do repositório).';

      if LAtuais.BancoSenha = '' then
        LForm.ActiveControl := LForm.edtBancoSenha
      else
        LForm.ActiveControl := LForm.edtPortalSenha;

      Result := LForm.ShowModal = mrOk;
    finally
      LForm.FController.Free;
    end;
  finally
    LForm.Free;
  end;
end;

procedure TfrmConfiguracao.btnSalvarClick(Sender: TObject);
var
  LCredenciais: TCredenciais;
  LMensagem: string;
begin
  LCredenciais.BancoUsuario := edtBancoUsuario.Text;
  LCredenciais.BancoSenha := edtBancoSenha.Text;
  LCredenciais.PortalUsuario := edtPortalUsuario.Text;
  LCredenciais.PortalSenha := edtPortalSenha.Text;

  if FController.Salvar(LCredenciais, LMensagem) then
    ModalResult := mrOk
  else
  begin
    lblMensagem.Font.Color := $002020B0;
    lblMensagem.Caption := LMensagem;
  end;
end;

end.
