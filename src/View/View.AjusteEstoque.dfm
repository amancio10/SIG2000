object frmAjusteEstoque: TfrmAjusteEstoque
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'Ajuste de estoque'
  ClientHeight = 300
  ClientWidth = 480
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
    Width = 120
    Height = 21
    Caption = 'Registrar entrada'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'Segoe UI Semibold'
    Font.Style = []
    ParentFont = False
  end
  object lblProduto: TLabel
    Left = 20
    Top = 46
    Width = 440
    Height = 17
    AutoSize = False
    Caption = ''
  end
  object lblSaldos: TLabel
    Left = 20
    Top = 68
    Width = 440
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
  object lblQuantidade: TLabel
    Left = 20
    Top = 100
    Width = 68
    Height = 17
    Caption = 'Quantidade'
  end
  object lblMotivo: TLabel
    Left = 20
    Top = 156
    Width = 240
    Height = 17
    Caption = 'Motivo (obrigat'#243'rio, at'#233' 200 caracteres)'
  end
  object lblMensagem: TLabel
    Left = 20
    Top = 210
    Width = 440
    Height = 40
    AutoSize = False
    Caption = ''
    Font.Charset = DEFAULT_CHARSET
    Font.Color = 2105536
    Font.Height = -13
    Font.Name = 'Segoe UI'
    Font.Style = []
    ParentFont = False
    WordWrap = True
  end
  object edtQuantidade: TEdit
    Left = 20
    Top = 120
    Width = 120
    Height = 25
    NumbersOnly = True
    TabOrder = 0
  end
  object edtMotivo: TEdit
    Left = 20
    Top = 176
    Width = 440
    Height = 25
    MaxLength = 200
    TabOrder = 1
  end
  object btnConfirmar: TButton
    Left = 262
    Top = 258
    Width = 96
    Height = 30
    Caption = 'Confirmar'
    Default = True
    TabOrder = 2
    OnClick = btnConfirmarClick
  end
  object btnCancelar: TButton
    Left = 364
    Top = 258
    Width = 96
    Height = 30
    Cancel = True
    Caption = 'Fechar'
    ModalResult = 2
    TabOrder = 3
  end
end
