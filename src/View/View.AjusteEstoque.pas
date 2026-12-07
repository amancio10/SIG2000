unit View.AjusteEstoque;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  Model.Entidades, Model.Servico.Estoque, Controller.Estoque;

type
  TfrmAjusteEstoque = class(TForm)
    lblTitulo: TLabel;
    lblProduto: TLabel;
    lblSaldos: TLabel;
    lblQuantidade: TLabel;
    edtQuantidade: TEdit;
    lblMotivo: TLabel;
    edtMotivo: TEdit;
    lblMensagem: TLabel;
    btnConfirmar: TButton;
    btnCancelar: TButton;
    procedure btnConfirmarClick(Sender: TObject);
  private
    FController: TEstoqueController;
    FProduto: TProdutoEstoque;
    FTipo: TTipoMovimento;
    FMensagemFinal: string;
    procedure MostrarSaldos(const AProduto: TProdutoEstoque; const AObservacao: string);
  public
    class function Executar(AController: TEstoqueController; const AProduto: TProdutoEstoque;
      const ATipo: TTipoMovimento; out AMensagem: string): Boolean;
  end;

implementation

{$R *.dfm}

class function TfrmAjusteEstoque.Executar(AController: TEstoqueController;
  const AProduto: TProdutoEstoque; const ATipo: TTipoMovimento; out AMensagem: string): Boolean;
var
  LForm: TfrmAjusteEstoque;
begin
  LForm := TfrmAjusteEstoque.Create(Application);
  try
    LForm.FController := AController;
    LForm.FProduto := AProduto;
    LForm.FTipo := ATipo;
    if ATipo = tmEntrada then
    begin
      LForm.Caption := 'Entrada de estoque';
      LForm.lblTitulo.Caption := 'Registrar entrada';
    end
    else
    begin
      LForm.Caption := 'Sa'#237'da de estoque';
      LForm.lblTitulo.Caption := 'Registrar sa'#237'da';
    end;
    LForm.lblProduto.Caption := Format('Produto %d  ·  portal %d  ·  %s',
      [AProduto.Id, AProduto.CodPortal, AProduto.Descricao]);
    LForm.MostrarSaldos(AProduto, 'ao abrir esta tela');
    LForm.ActiveControl := LForm.edtQuantidade;

    Result := LForm.ShowModal = mrOk;
    AMensagem := LForm.FMensagemFinal;
  finally
    LForm.Free;
  end;
end;

procedure TfrmAjusteEstoque.MostrarSaldos(const AProduto: TProdutoEstoque; const AObservacao: string);
begin
  lblSaldos.Caption := Format('Físico: %d    Reservado: %d    Disponível: %d   (%s)',
    [AProduto.QtdFisica, AProduto.QtdReservada, AProduto.Disponivel, AObservacao]);
end;

procedure TfrmAjusteEstoque.btnConfirmarClick(Sender: TObject);
var
  LResultado: TResultadoAjuste;
begin
  LResultado := FController.RegistrarMovimento(FProduto.Id, FTipo, edtQuantidade.Text, edtMotivo.Text);
  if LResultado.Sucesso then
  begin
    FMensagemFinal := LResultado.Mensagem;
    ModalResult := mrOk;
    Exit;
  end;

  // Recusa: mantém a tela aberta com o saldo atual relido do banco.
  lblMensagem.Caption := LResultado.Mensagem;
  if LResultado.Produto.Id > 0 then
    MostrarSaldos(LResultado.Produto, 'saldo atual');
  Beep;
end;

end.
