object frmConfiguracao: TfrmConfiguracao
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'SIG 2000 - Configura'#231#227'o local'
  ClientHeight = 430
  ClientWidth = 480
  Color = clWindow
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -13
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  TextHeight = 17
  object lblTitulo: TLabel
    Left = 20
    Top = 16
    Width = 180
    Height = 21
    Caption = 'Credenciais desta instala'#231#227'o'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'Segoe UI Semibold'
    Font.Style = []
    ParentFont = False
  end
  object lblOrientacao: TLabel
    Left = 20
    Top = 44
    Width = 440
    Height = 80
    AutoSize = False
    Caption = ''
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clGrayText
    Font.Height = -12
    Font.Name = 'Segoe UI'
    Font.Style = []
    ParentFont = False
    WordWrap = True
  end
  object lblMensagem: TLabel
    Left = 20
    Top = 354
    Width = 440
    Height = 20
    AutoSize = False
    Caption = ''
    WordWrap = True
  end
  object grpBanco: TGroupBox
    Left = 20
    Top = 130
    Width = 440
    Height = 104
    Caption = ' Banco Firebird '
    TabOrder = 0
    object lblBancoUsuario: TLabel
      Left = 16
      Top = 24
      Width = 47
      Height = 17
      Caption = 'Usu'#225'rio'
    end
    object lblBancoSenha: TLabel
      Left = 224
      Top = 24
      Width = 38
      Height = 17
      Caption = 'Senha'
    end
    object edtBancoUsuario: TEdit
      Left = 16
      Top = 44
      Width = 196
      Height = 25
      TabOrder = 0
    end
    object edtBancoSenha: TEdit
      Left = 224
      Top = 44
      Width = 200
      Height = 25
      PasswordChar = '*'
      TabOrder = 1
    end
  end
  object grpPortal: TGroupBox
    Left = 20
    Top = 242
    Width = 440
    Height = 104
    Caption = ' Portal B2B (DummyJSON) '
    TabOrder = 1
    object lblPortalUsuario: TLabel
      Left = 16
      Top = 24
      Width = 47
      Height = 17
      Caption = 'Usu'#225'rio'
    end
    object lblPortalSenha: TLabel
      Left = 224
      Top = 24
      Width = 38
      Height = 17
      Caption = 'Senha'
    end
    object edtPortalUsuario: TEdit
      Left = 16
      Top = 44
      Width = 196
      Height = 25
      TabOrder = 0
    end
    object edtPortalSenha: TEdit
      Left = 224
      Top = 44
      Width = 200
      Height = 25
      PasswordChar = '*'
      TabOrder = 1
    end
  end
  object btnSalvar: TButton
    Left = 262
    Top = 386
    Width = 96
    Height = 30
    Caption = 'Salvar'
    Default = True
    TabOrder = 2
    OnClick = btnSalvarClick
  end
  object btnCancelar: TButton
    Left = 364
    Top = 386
    Width = 96
    Height = 30
    Cancel = True
    Caption = 'Cancelar'
    ModalResult = 2
    TabOrder = 3
  end
end
