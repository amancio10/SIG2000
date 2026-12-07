object frmPrincipal: TfrmPrincipal
  Left = 0
  Top = 0
  Caption = 'SIG 2000 '#8212' Importa'#231#227'o de pedidos B2B com reserva de estoque'
  ClientHeight = 700
  ClientWidth = 1120
  Color = clBtnFace
  Constraints.MinHeight = 560
  Constraints.MinWidth = 900
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -13
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCloseQuery = FormCloseQuery
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  OnShow = FormShow
  TextHeight = 17
  object pgcPrincipal: TPageControl
    AlignWithMargins = True
    Left = 8
    Top = 8
    Width = 1104
    Height = 660
    Margins.Left = 8
    Margins.Top = 8
    Margins.Right = 8
    Margins.Bottom = 4
    ActivePage = tsImportacao
    Align = alClient
    TabOrder = 0
    OnChange = pgcPrincipalChange
    object tsImportacao: TTabSheet
      Caption = '  Importa'#231#227'o e hist'#243'rico  '
      object pnlImportar: TPanel
        Left = 0
        Top = 0
        Width = 1096
        Height = 72
        Align = alTop
        BevelOuter = bvNone
        TabOrder = 0
        object lblNumeroPedido: TLabel
          Left = 16
          Top = 10
          Width = 168
          Height = 17
          Caption = 'N'#250'mero do pedido no portal'
        end
        object lblModo: TLabel
          Left = 344
          Top = 36
          Width = 600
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
        object edtNumeroPedido: TEdit
          Left = 16
          Top = 32
          Width = 150
          Height = 25
          NumbersOnly = True
          TabOrder = 0
          OnKeyPress = edtNumeroPedidoKeyPress
        end
        object btnImportar: TButton
          Left = 176
          Top = 30
          Width = 150
          Height = 29
          Caption = 'Importar pedido'
          TabOrder = 1
          OnClick = btnImportarClick
        end
      end
      object pnlResultado: TPanel
        AlignWithMargins = True
        Left = 16
        Top = 72
        Width = 1064
        Height = 52
        Margins.Left = 16
        Margins.Top = 0
        Margins.Right = 16
        Margins.Bottom = 4
        Align = alTop
        BevelOuter = bvNone
        Color = 16119285
        ParentBackground = False
        TabOrder = 1
        object lblResultado: TLabel
          AlignWithMargins = True
          Left = 12
          Top = 6
          Width = 1040
          Height = 40
          Margins.Left = 12
          Margins.Top = 6
          Margins.Right = 12
          Margins.Bottom = 6
          Align = alClient
          AutoSize = False
          Caption = ''
          Layout = tlCenter
          WordWrap = True
        end
      end
      object pnlHistoricoTitulo: TPanel
        Left = 0
        Top = 128
        Width = 1096
        Height = 34
        Align = alTop
        BevelOuter = bvNone
        TabOrder = 2
        object lblHistorico: TLabel
          Left = 16
          Top = 10
          Width = 160
          Height = 17
          Caption = 'Hist'#243'rico de tentativas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWindowText
          Font.Height = -13
          Font.Name = 'Segoe UI Semibold'
          Font.Style = []
          ParentFont = False
        end
      end
      object grdTentativas: TDBGrid
        AlignWithMargins = True
        Left = 16
        Top = 162
        Width = 1064
        Height = 300
        Margins.Left = 16
        Margins.Top = 0
        Margins.Right = 16
        Margins.Bottom = 4
        Align = alClient
        DataSource = dsTentativas
        Options = [dgTitles, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgRowSelect, dgAlwaysShowSelection, dgCancelOnExit, dgTitleHotTrack]
        ReadOnly = True
        TabOrder = 3
        TitleFont.Charset = DEFAULT_CHARSET
        TitleFont.Color = clWindowText
        TitleFont.Height = -13
        TitleFont.Name = 'Segoe UI Semibold'
        TitleFont.Style = []
        OnDrawColumnCell = grdTentativasDrawColumnCell
        Columns = <
          item
            Expanded = False
            FieldName = 'ID'
            Title.Caption = 'Tentativa'
            Width = 75
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'COD_PEDIDO_PORTAL'
            Title.Caption = 'Pedido portal'
            Width = 95
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'INICIO'
            Title.Caption = 'In'#237'cio'
            Width = 140
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'FIM'
            Title.Caption = 'Fim'
            Width = 140
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'STATUS'
            Title.Caption = 'Resultado'
            Width = 170
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'TENTATIVA_ORIGEM_ID'
            Title.Caption = 'Origem'
            Width = 65
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'MENSAGEM'
            Title.Caption = 'Mensagem'
            Width = 700
            Visible = True
          end>
      end
      object mmoMensagem: TMemo
        AlignWithMargins = True
        Left = 16
        Top = 470
        Width = 1064
        Height = 72
        Margins.Left = 16
        Margins.Top = 4
        Margins.Right = 16
        Margins.Bottom = 0
        Align = alBottom
        ReadOnly = True
        ScrollBars = ssVertical
        TabOrder = 4
      end
      object pnlAcoesHistorico: TPanel
        Left = 0
        Top = 580
        Width = 1096
        Height = 48
        Align = alBottom
        BevelOuter = bvNone
        TabOrder = 5
        object btnTentarNovamente: TButton
          Left = 16
          Top = 9
          Width = 150
          Height = 30
          Caption = 'Tentar novamente'
          Enabled = False
          TabOrder = 0
          OnClick = btnTentarNovamenteClick
        end
        object btnCadastrarClienteRejeicao: TButton
          Left = 176
          Top = 9
          Width = 150
          Height = 30
          Caption = 'Cadastrar cliente'
          Enabled = False
          TabOrder = 1
          OnClick = btnCadastrarClienteRejeicaoClick
        end
        object btnVerPedido: TButton
          Left = 336
          Top = 9
          Width = 150
          Height = 30
          Caption = 'Ver pedido'
          Enabled = False
          TabOrder = 2
          OnClick = btnVerPedidoClick
        end
        object btnAtualizarHistorico: TButton
          Left = 496
          Top = 9
          Width = 150
          Height = 30
          Caption = 'Atualizar'
          TabOrder = 3
          OnClick = btnAtualizarHistoricoClick
        end
      end
    end
    object tsPedidos: TTabSheet
      Caption = '  Pedidos  '
      ImageIndex = 1
      object pnlPedidosTopo: TPanel
        Left = 0
        Top = 0
        Width = 1096
        Height = 46
        Align = alTop
        BevelOuter = bvNone
        TabOrder = 0
        object lblPedidos: TLabel
          Left = 16
          Top = 14
          Width = 120
          Height = 17
          Caption = 'Pedidos importados'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWindowText
          Font.Height = -13
          Font.Name = 'Segoe UI Semibold'
          Font.Style = []
          ParentFont = False
        end
        object btnAtualizarPedidos: TButton
          Left = 300
          Top = 8
          Width = 120
          Height = 30
          Caption = 'Atualizar'
          TabOrder = 0
          OnClick = btnAtualizarPedidosClick
        end
      end
      object grdPedidos: TDBGrid
        AlignWithMargins = True
        Left = 16
        Top = 46
        Width = 1064
        Height = 200
        Margins.Left = 16
        Margins.Top = 0
        Margins.Right = 16
        Margins.Bottom = 0
        Align = alTop
        DataSource = dsPedidos
        Options = [dgTitles, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgRowSelect, dgAlwaysShowSelection, dgCancelOnExit, dgTitleHotTrack]
        ReadOnly = True
        TabOrder = 1
        TitleFont.Charset = DEFAULT_CHARSET
        TitleFont.Color = clWindowText
        TitleFont.Height = -13
        TitleFont.Name = 'Segoe UI Semibold'
        TitleFont.Style = []
        Columns = <
          item
            Expanded = False
            FieldName = 'COD_PORTAL'
            Title.Caption = 'Pedido portal'
            Width = 100
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'ID'
            Title.Caption = 'Venda interna'
            Width = 100
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'CLIENTE'
            Title.Caption = 'Cliente (ERP)'
            Width = 300
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'CLIENTE_COD_PORTAL'
            Title.Caption = 'Cliente portal'
            Width = 100
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'DATA_IMPORTACAO'
            Title.Caption = 'Importado em'
            Width = 150
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'TOTAL_LIQUIDO'
            Title.Caption = 'Total l'#237'quido'
            Width = 140
            Visible = True
          end>
      end
      object splPedidos: TSplitter
        Left = 0
        Top = 246
        Width = 1096
        Height = 6
        Cursor = crVSplit
        Align = alTop
      end
      object pnlItensTitulo: TPanel
        Left = 0
        Top = 252
        Width = 1096
        Height = 30
        Align = alTop
        BevelOuter = bvNone
        TabOrder = 2
        object lblItens: TLabel
          Left = 16
          Top = 6
          Width = 100
          Height = 17
          Caption = 'Itens do pedido'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWindowText
          Font.Height = -13
          Font.Name = 'Segoe UI Semibold'
          Font.Style = []
          ParentFont = False
        end
      end
      object grdItens: TDBGrid
        AlignWithMargins = True
        Left = 16
        Top = 282
        Width = 1064
        Height = 296
        Margins.Left = 16
        Margins.Top = 0
        Margins.Right = 16
        Margins.Bottom = 0
        Align = alClient
        DataSource = dsItens
        Options = [dgTitles, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgRowSelect, dgAlwaysShowSelection, dgCancelOnExit, dgTitleHotTrack]
        ReadOnly = True
        TabOrder = 3
        TitleFont.Charset = DEFAULT_CHARSET
        TitleFont.Color = clWindowText
        TitleFont.Height = -13
        TitleFont.Name = 'Segoe UI Semibold'
        TitleFont.Style = []
        Columns = <
          item
            Expanded = False
            FieldName = 'SEQUENCIA'
            Title.Caption = 'Seq.'
            Width = 50
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'PRODUTO_ID'
            Title.Caption = 'Produto (ERP)'
            Width = 100
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'PRODUTO_COD_PORTAL'
            Title.Caption = 'Produto portal'
            Width = 100
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'DESCRICAO'
            Title.Caption = 'Descri'#231#227'o'
            Width = 300
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'QUANTIDADE'
            Title.Caption = 'Quantidade'
            Width = 90
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'PRECO_UNITARIO'
            Title.Caption = 'Pre'#231'o unit'#225'rio'
            Width = 120
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'TOTAL_LIQUIDO'
            Title.Caption = 'Valor l'#237'quido'
            Width = 130
            Visible = True
          end>
      end
      object pnlTotalPedido: TPanel
        Left = 0
        Top = 578
        Width = 1096
        Height = 50
        Align = alBottom
        BevelOuter = bvNone
        TabOrder = 4
        object lblTotalPedido: TLabel
          Left = 16
          Top = 16
          Width = 4
          Height = 17
          Caption = ''
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWindowText
          Font.Height = -13
          Font.Name = 'Segoe UI Semibold'
          Font.Style = []
          ParentFont = False
        end
      end
    end
    object tsClientes: TTabSheet
      Caption = '  Clientes  '
      ImageIndex = 2
      object pnlClientesTopo: TPanel
        Left = 0
        Top = 0
        Width = 1096
        Height = 64
        Align = alTop
        BevelOuter = bvNone
        TabOrder = 0
        object lblBuscaCliente: TLabel
          Left = 16
          Top = 8
          Width = 330
          Height = 17
          Caption = 'Pesquisar por nome, c'#243'digo interno ou c'#243'digo do portal'
        end
        object edtBuscaCliente: TEdit
          Left = 16
          Top = 30
          Width = 300
          Height = 25
          TabOrder = 0
          OnKeyPress = edtBuscaClienteKeyPress
        end
        object btnBuscarCliente: TButton
          Left = 326
          Top = 28
          Width = 110
          Height = 29
          Caption = 'Pesquisar'
          TabOrder = 1
          OnClick = btnBuscarClienteClick
        end
        object btnNovoCliente: TButton
          Left = 446
          Top = 28
          Width = 130
          Height = 29
          Caption = 'Novo cliente'
          TabOrder = 2
          OnClick = btnNovoClienteClick
        end
      end
      object pnlClientesAviso: TPanel
        AlignWithMargins = True
        Left = 16
        Top = 64
        Width = 1064
        Height = 40
        Margins.Left = 16
        Margins.Top = 0
        Margins.Right = 16
        Margins.Bottom = 6
        Align = alTop
        BevelOuter = bvNone
        Color = 16119285
        ParentBackground = False
        TabOrder = 1
        object lblClientesAviso: TLabel
          AlignWithMargins = True
          Left = 12
          Top = 4
          Width = 1040
          Height = 32
          Margins.Left = 12
          Margins.Top = 4
          Margins.Right = 12
          Margins.Bottom = 4
          Align = alClient
          AutoSize = False
          Caption = ''
          Layout = tlCenter
          WordWrap = True
        end
      end
      object grdClientes: TDBGrid
        AlignWithMargins = True
        Left = 16
        Top = 110
        Width = 1064
        Height = 500
        Margins.Left = 16
        Margins.Top = 0
        Margins.Right = 16
        Margins.Bottom = 16
        Align = alClient
        DataSource = dsClientes
        Options = [dgTitles, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgRowSelect, dgAlwaysShowSelection, dgCancelOnExit, dgTitleHotTrack]
        ReadOnly = True
        TabOrder = 2
        TitleFont.Charset = DEFAULT_CHARSET
        TitleFont.Color = clWindowText
        TitleFont.Height = -13
        TitleFont.Name = 'Segoe UI Semibold'
        TitleFont.Style = []
        Columns = <
          item
            Expanded = False
            FieldName = 'ID'
            Title.Caption = 'C'#243'digo interno (ERP)'
            Width = 160
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'COD_PORTAL'
            Title.Caption = 'C'#243'digo do portal'
            Width = 140
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'NOME'
            Title.Caption = 'Nome'
            Width = 500
            Visible = True
          end>
      end
    end
    object tsEstoque: TTabSheet
      Caption = '  Estoque  '
      ImageIndex = 3
      object pnlEstoqueTopo: TPanel
        Left = 0
        Top = 0
        Width = 1096
        Height = 64
        Align = alTop
        BevelOuter = bvNone
        TabOrder = 0
        object lblBuscaProduto: TLabel
          Left = 16
          Top = 8
          Width = 340
          Height = 17
          Caption = 'Pesquisar por c'#243'digo interno, c'#243'digo do portal ou descri'#231#227'o'
        end
        object edtBuscaProduto: TEdit
          Left = 16
          Top = 30
          Width = 300
          Height = 25
          TabOrder = 0
          OnKeyPress = edtBuscaProdutoKeyPress
        end
        object btnBuscarProduto: TButton
          Left = 326
          Top = 28
          Width = 110
          Height = 29
          Caption = 'Pesquisar'
          TabOrder = 1
          OnClick = btnBuscarProdutoClick
        end
        object btnEntrada: TButton
          Left = 466
          Top = 28
          Width = 120
          Height = 29
          Caption = 'Entrada'
          Enabled = False
          TabOrder = 2
          OnClick = btnEntradaClick
        end
        object btnSaida: TButton
          Left = 596
          Top = 28
          Width = 120
          Height = 29
          Caption = 'Sa'#237'da'
          Enabled = False
          TabOrder = 3
          OnClick = btnSaidaClick
        end
      end
      object pnlEstoqueAviso: TPanel
        AlignWithMargins = True
        Left = 16
        Top = 64
        Width = 1064
        Height = 40
        Margins.Left = 16
        Margins.Top = 0
        Margins.Right = 16
        Margins.Bottom = 6
        Align = alTop
        BevelOuter = bvNone
        Color = 16119285
        ParentBackground = False
        TabOrder = 1
        object lblEstoqueAviso: TLabel
          AlignWithMargins = True
          Left = 12
          Top = 4
          Width = 1040
          Height = 32
          Margins.Left = 12
          Margins.Top = 4
          Margins.Right = 12
          Margins.Bottom = 4
          Align = alClient
          AutoSize = False
          Caption = ''
          Layout = tlCenter
          WordWrap = True
        end
      end
      object grdProdutos: TDBGrid
        AlignWithMargins = True
        Left = 16
        Top = 110
        Width = 1064
        Height = 230
        Margins.Left = 16
        Margins.Top = 0
        Margins.Right = 16
        Margins.Bottom = 0
        Align = alTop
        DataSource = dsProdutos
        Options = [dgTitles, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgRowSelect, dgAlwaysShowSelection, dgCancelOnExit, dgTitleHotTrack]
        ReadOnly = True
        TabOrder = 2
        TitleFont.Charset = DEFAULT_CHARSET
        TitleFont.Color = clWindowText
        TitleFont.Height = -13
        TitleFont.Name = 'Segoe UI Semibold'
        TitleFont.Style = []
        Columns = <
          item
            Expanded = False
            FieldName = 'ID'
            Title.Caption = 'C'#243'digo interno'
            Width = 110
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'COD_PORTAL'
            Title.Caption = 'C'#243'digo portal'
            Width = 100
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'DESCRICAO'
            Title.Caption = 'Descri'#231#227'o'
            Width = 380
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'QTD_FISICA'
            Title.Caption = 'F'#237'sico'
            Width = 90
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'QTD_RESERVADA'
            Title.Caption = 'Reservado'
            Width = 90
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'DISPONIVEL'
            Title.Caption = 'Dispon'#237'vel'
            Width = 90
            Visible = True
          end>
      end
      object splEstoque: TSplitter
        Left = 0
        Top = 340
        Width = 1096
        Height = 6
        Cursor = crVSplit
        Align = alTop
      end
      object pnlMovimentosTitulo: TPanel
        Left = 0
        Top = 346
        Width = 1096
        Height = 32
        Align = alTop
        BevelOuter = bvNone
        TabOrder = 3
        object lblMovimentos: TLabel
          Left = 16
          Top = 8
          Width = 140
          Height = 17
          Caption = 'Movimentos de estoque'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWindowText
          Font.Height = -13
          Font.Name = 'Segoe UI Semibold'
          Font.Style = []
          ParentFont = False
        end
        object chkTodosMovimentos: TCheckBox
          Left = 600
          Top = 7
          Width = 320
          Height = 19
          Caption = 'Mostrar movimentos de todos os produtos'
          TabOrder = 0
          OnClick = chkTodosMovimentosClick
        end
      end
      object grdMovimentos: TDBGrid
        AlignWithMargins = True
        Left = 16
        Top = 378
        Width = 1064
        Height = 234
        Margins.Left = 16
        Margins.Top = 0
        Margins.Right = 16
        Margins.Bottom = 16
        Align = alClient
        DataSource = dsMovimentos
        Options = [dgTitles, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgRowSelect, dgAlwaysShowSelection, dgCancelOnExit, dgTitleHotTrack]
        ReadOnly = True
        TabOrder = 4
        TitleFont.Charset = DEFAULT_CHARSET
        TitleFont.Color = clWindowText
        TitleFont.Height = -13
        TitleFont.Name = 'Segoe UI Semibold'
        TitleFont.Style = []
        Columns = <
          item
            Expanded = False
            FieldName = 'DATA_HORA'
            Title.Caption = 'Data/hora'
            Width = 140
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'PRODUTO'
            Title.Caption = 'Produto'
            Width = 220
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'TIPO'
            Title.Caption = 'Tipo'
            Width = 80
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'QUANTIDADE'
            Title.Caption = 'Quantidade'
            Width = 90
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'MOTIVO'
            Title.Caption = 'Motivo'
            Width = 280
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'FISICO_ANTERIOR'
            Title.Caption = 'F'#237'sico anterior'
            Width = 110
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'FISICO_POSTERIOR'
            Title.Caption = 'F'#237'sico posterior'
            Width = 115
            Visible = True
          end>
      end
    end
  end
  object sbStatus: TStatusBar
    Left = 0
    Top = 672
    Width = 1120
    Height = 28
    Panels = <>
    SimplePanel = True
  end
  object qryTentativas: TFDQuery
    AfterOpen = qryAfterOpen
    AfterScroll = qryTentativasAfterScroll
    Connection = dmConexao.fdConexao
    Left = 760
    Top = 8
  end
  object dsTentativas: TDataSource
    DataSet = qryTentativas
    Left = 840
    Top = 8
  end
  object qryPedidos: TFDQuery
    AfterOpen = qryAfterOpen
    AfterScroll = qryPedidosAfterScroll
    Connection = dmConexao.fdConexao
    Left = 760
    Top = 64
  end
  object dsPedidos: TDataSource
    DataSet = qryPedidos
    Left = 840
    Top = 64
  end
  object qryItens: TFDQuery
    AfterOpen = qryAfterOpen
    MasterSource = dsPedidos
    MasterFields = 'ID'
    Connection = dmConexao.fdConexao
    Left = 920
    Top = 64
  end
  object dsItens: TDataSource
    DataSet = qryItens
    Left = 1000
    Top = 64
  end
  object qryClientes: TFDQuery
    AfterOpen = qryAfterOpen
    Connection = dmConexao.fdConexao
    Left = 760
    Top = 120
  end
  object dsClientes: TDataSource
    DataSet = qryClientes
    Left = 840
    Top = 120
  end
  object qryProdutos: TFDQuery
    AfterOpen = qryAfterOpen
    AfterScroll = qryProdutosAfterScroll
    Connection = dmConexao.fdConexao
    Left = 760
    Top = 176
  end
  object dsProdutos: TDataSource
    DataSet = qryProdutos
    Left = 840
    Top = 176
  end
  object qryMovimentos: TFDQuery
    AfterOpen = qryAfterOpen
    Connection = dmConexao.fdConexao
    Left = 920
    Top = 176
  end
  object dsMovimentos: TDataSource
    DataSet = qryMovimentos
    Left = 1000
    Top = 176
  end
end
