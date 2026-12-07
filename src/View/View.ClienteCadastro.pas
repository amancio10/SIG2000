unit View.ClienteCadastro;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  Model.Entidades, Model.Servico.Cliente, Controller.Cliente;

type
  TfrmClienteCadastro = class(TForm)
    lblTitulo: TLabel;
    lblCodPortal: TLabel;
    edtCodPortal: TEdit;
    lblNome: TLabel;
    edtNome: TEdit;
    lblMensagem: TLabel;
    btnSalvar: TButton;
    btnCancelar: TButton;
    lblOrigem: TLabel;
    procedure btnSalvarClick(Sender: TObject);
  private
    FController: TClienteController;
    FCliente: TCliente;
  public
    { Abre o cadastro. ACodPortal > 0 preenche o código (vindo de uma rejeição). }
    class function Executar(AController: TClienteController; const ACodPortal: Integer;
      out ACliente: TCliente; out AMensagem: string): Boolean;
  end;

implementation

{$R *.dfm}

class function TfrmClienteCadastro.Executar(AController: TClienteController;
  const ACodPortal: Integer; out ACliente: TCliente; out AMensagem: string): Boolean;
var
  LForm: TfrmClienteCadastro;
begin
  LForm := TfrmClienteCadastro.Create(Application);
  try
    LForm.FController := AController;
    if ACodPortal > 0 then
    begin
      LForm.edtCodPortal.Text := ACodPortal.ToString;
      LForm.lblOrigem.Caption := Format('Código %d preenchido a partir da rejeição do pedido.', [ACodPortal]);
      LForm.ActiveControl := LForm.edtNome;
    end
    else
    begin
      LForm.lblOrigem.Caption := 'Informe o código do cliente no portal (userId) e o nome.';
      LForm.ActiveControl := LForm.edtCodPortal;
    end;

    Result := LForm.ShowModal = mrOk;
    if Result then
    begin
      ACliente := LForm.FCliente;
      AMensagem := LForm.lblMensagem.Caption;
    end;
  finally
    LForm.Free;
  end;
end;

procedure TfrmClienteCadastro.btnSalvarClick(Sender: TObject);
var
  LResultado: TResultadoCadastro;
begin
  LResultado := FController.Cadastrar(edtCodPortal.Text, edtNome.Text);
  lblMensagem.Caption := LResultado.Mensagem;
  if LResultado.Sucesso then
  begin
    FCliente := LResultado.Cliente;
    ModalResult := mrOk;
  end
  else
  begin
    lblMensagem.Font.Color := $002020C0;
    lblMensagem.Visible := True;
    Beep;
  end;
end;

end.
