object frmClienteCadastro: TfrmClienteCadastro
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'Cadastrar cliente'
  ClientHeight = 268
  ClientWidth = 440
  Color = clWindow
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -13
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poMainFormCenter
  TextHeight = 17
  object lblTitulo: TLabel
    Left = 20
    Top = 16
    Width = 117
    Height = 21
    Caption = 'Cadastrar cliente'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'Segoe UI Semibold'
    Font.Style = []
    ParentFont = False
  end
  object lblOrigem: TLabel
    Left = 20
    Top = 42
    Width = 400
    Height = 17
    AutoSize = False
    Caption = ''
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clGrayText
    Font.Height = -12
    Font.Name = 'Segoe UI'
    Font.Style = []
    ParentFont = False
  end
  object lblCodPortal: TLabel
    Left = 20
    Top = 72
    Width = 160
    Height = 17
    Caption = 'C'#243'digo do portal (userId)'
  end
  object lblNome: TLabel
    Left = 20
    Top = 128
    Width = 230
    Height = 17
    Caption = 'Nome (obrigat'#243'rio, at'#233' 100 caracteres)'
  end
  object lblMensagem: TLabel
    Left = 20
    Top = 182
    Width = 400
    Height = 36
    AutoSize = False
    Caption = ''
    WordWrap = True
  end
  object edtCodPortal: TEdit
    Left = 20
    Top = 92
    Width = 140
    Height = 25
    NumbersOnly = True
    TabOrder = 0
  end
  object edtNome: TEdit
    Left = 20
    Top = 148
    Width = 400
    Height = 25
    MaxLength = 100
    TabOrder = 1
  end
  object btnSalvar: TButton
    Left = 222
    Top = 226
    Width = 96
    Height = 30
    Caption = 'Salvar'
    Default = True
    TabOrder = 2
    OnClick = btnSalvarClick
  end
  object btnCancelar: TButton
    Left = 324
    Top = 226
    Width = 96
    Height = 30
    Cancel = True
    Caption = 'Cancelar'
    ModalResult = 2
    TabOrder = 3
  end
end
