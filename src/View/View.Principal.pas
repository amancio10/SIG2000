unit View.Principal;

{ Tela principal.

  As consultas exibidas nas grades (histórico, pedidos e itens, clientes,
  produtos e movimentos) são TFDQuery desta tela, somente leitura, ligadas à
  conexão principal do DataModule (dmConexao.fdConexao). O SQL de cada uma
  fica nas constantes SQL_* desta unit (não no .dfm).

  Toda gravação (importação, cadastro de cliente, entrada e saída de estoque)
  passa pelos Controllers, que usam os serviços do Model com as transações e
  bloqueios adequados. }

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  System.UITypes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.ExtCtrls,
  Vcl.ComCtrls, Vcl.Grids, Vcl.DBGrids,
  Data.DB, FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param,
  FireDAC.Stan.Error, FireDAC.DatS, FireDAC.Phys.Intf, FireDAC.DApt.Intf,
  FireDAC.Stan.Async, FireDAC.DApt, FireDAC.Comp.DataSet, FireDAC.Comp.Client,
  Model.Entidades, Model.Servico.Importacao,
  Controller.Importacao, Controller.Cliente, Controller.Estoque;

type
  TTipoAviso = (taNeutro, taSucesso, taAtencao, taErro);

  TfrmPrincipal = class(TForm)
    pgcPrincipal: TPageControl;
    tsImportacao: TTabSheet;
    tsPedidos: TTabSheet;
    tsClientes: TTabSheet;
    tsEstoque: TTabSheet;
    sbStatus: TStatusBar;
    // Importação e histórico
    pnlImportar: TPanel;
    lblNumeroPedido: TLabel;
    edtNumeroPedido: TEdit;
    btnImportar: TButton;
    lblModo: TLabel;
    pnlResultado: TPanel;
    lblResultado: TLabel;
    pnlHistoricoTitulo: TPanel;
    lblHistorico: TLabel;
    grdTentativas: TDBGrid;
    mmoMensagem: TMemo;
    pnlAcoesHistorico: TPanel;
    btnTentarNovamente: TButton;
    btnCadastrarClienteRejeicao: TButton;
    btnVerPedido: TButton;
    btnAtualizarHistorico: TButton;
    qryTentativas: TFDQuery;
    dsTentativas: TDataSource;
    // Pedidos
    pnlPedidosTopo: TPanel;
    lblPedidos: TLabel;
    btnAtualizarPedidos: TButton;
    grdPedidos: TDBGrid;
    splPedidos: TSplitter;
    pnlItensTitulo: TPanel;
    lblItens: TLabel;
    grdItens: TDBGrid;
    pnlTotalPedido: TPanel;
    lblTotalPedido: TLabel;
    qryPedidos: TFDQuery;
    dsPedidos: TDataSource;
    qryItens: TFDQuery;
    dsItens: TDataSource;
    // Clientes
    pnlClientesTopo: TPanel;
    lblBuscaCliente: TLabel;
    edtBuscaCliente: TEdit;
    btnBuscarCliente: TButton;
    btnNovoCliente: TButton;
    grdClientes: TDBGrid;
    pnlClientesAviso: TPanel;
    lblClientesAviso: TLabel;
    qryClientes: TFDQuery;
    dsClientes: TDataSource;
    // Estoque
    pnlEstoqueTopo: TPanel;
    lblBuscaProduto: TLabel;
    edtBuscaProduto: TEdit;
    btnBuscarProduto: TButton;
    btnEntrada: TButton;
    btnSaida: TButton;
    pnlEstoqueAviso: TPanel;
    lblEstoqueAviso: TLabel;
    grdProdutos: TDBGrid;
    splEstoque: TSplitter;
    pnlMovimentosTitulo: TPanel;
    lblMovimentos: TLabel;
    chkTodosMovimentos: TCheckBox;
    grdMovimentos: TDBGrid;
    qryProdutos: TFDQuery;
    dsProdutos: TDataSource;
    qryMovimentos: TFDQuery;
    dsMovimentos: TDataSource;

    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure pgcPrincipalChange(Sender: TObject);
    procedure qryAfterOpen(DataSet: TDataSet);
    procedure btnImportarClick(Sender: TObject);
    procedure edtNumeroPedidoKeyPress(Sender: TObject; var Key: Char);
    procedure qryTentativasAfterScroll(DataSet: TDataSet);
    procedure grdTentativasDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure btnTentarNovamenteClick(Sender: TObject);
    procedure btnCadastrarClienteRejeicaoClick(Sender: TObject);
    procedure btnVerPedidoClick(Sender: TObject);
    procedure btnAtualizarHistoricoClick(Sender: TObject);
    procedure btnAtualizarPedidosClick(Sender: TObject);
    procedure qryPedidosAfterScroll(DataSet: TDataSet);
    procedure btnBuscarClienteClick(Sender: TObject);
    procedure btnNovoClienteClick(Sender: TObject);
    procedure edtBuscaClienteKeyPress(Sender: TObject; var Key: Char);
    procedure btnBuscarProdutoClick(Sender: TObject);
    procedure edtBuscaProdutoKeyPress(Sender: TObject; var Key: Char);
    procedure qryProdutosAfterScroll(DataSet: TDataSet);
    procedure chkTodosMovimentosClick(Sender: TObject);
    procedure btnEntradaClick(Sender: TObject);
    procedure btnSaidaClick(Sender: TObject);
  private
    FImportacao: TImportacaoController;
    FClientes: TClienteController;
    FEstoque: TEstoqueController;

    procedure Avisar(APainel: TPanel; ALabel: TLabel; const ATexto: string; const ATipo: TTipoAviso);
    function TipoAvisoDoStatus(const AStatus: TStatusTentativa): TTipoAviso;
    procedure Reabrir(AQuery: TFDQuery; const ACampoChave: string; const AChave: Variant);

    procedure CarregarTentativas(const ASelecionarId: Integer = 0);
    function TentativaSelecionada(out ATentativa: TTentativa): Boolean;
    procedure AtualizarAcoesHistorico;
    procedure IniciarImportacao;
    procedure AoConcluirImportacao(AResultado: TResultadoImportacao);
    procedure AoFalharImportacao(AErro: string);
    procedure DefinirOcupado(const AOcupado: Boolean);

    procedure CarregarPedidos(const ASelecionarCodPortal: Integer = 0);

    procedure CarregarClientes(const ASelecionarId: Integer = 0);
    procedure AbrirCadastroCliente(const ACodPortal: Integer);

    procedure CarregarProdutos(const ASelecionarId: Integer = 0);
    function ProdutoSelecionadoId: Integer;
    procedure CarregarMovimentos;
    procedure AbrirAjuste(const ATipo: TTipoMovimento);
  end;

var
  frmPrincipal: TfrmPrincipal;

implementation

{$R *.dfm}

uses
  Model.Config, Model.Conexao, View.ClienteCadastro, View.AjusteEstoque;

const
  COR_FUNDO: array[TTipoAviso] of TColor = ($00F5F5F5, $00E3F3E3, $00D9F3FF, $00E4E4FB);
  COR_TEXTO: array[TTipoAviso] of TColor = ($00404040, $00206020, $00004A80, $002020B0);
  FORMATO_MOEDA = 'R$ #,##0.00';
  FORMATO_DATA_HORA = 'dd/mm/yyyy hh:nn:ss';

  { ---- SQL das consultas da tela (somente leitura) ----
    %s = cláusula WHERE montada conforme o filtro informado (vazia sem filtro),
    para o Firebird usar os índices quando há filtro por código. }

  SQL_TENTATIVAS =
    'SELECT ID, COD_PEDIDO_PORTAL, INICIO, FIM, STATUS, TENTATIVA_ORIGEM_ID, MENSAGEM' +
    '  FROM IMPORTACAO_TENTATIVA' +
    ' ORDER BY ID DESC';

  SQL_PEDIDOS =
    'SELECT PE.ID, PE.COD_PORTAL, PE.CLIENTE_ID,' +
    '       PE.CLIENTE_ID || '' - '' || C.NOME AS CLIENTE,' +
    '       C.COD_PORTAL AS CLIENTE_COD_PORTAL, PE.DATA_IMPORTACAO, PE.TOTAL_LIQUIDO,' +
    '       (SELECT SUM(I.TOTAL_LIQUIDO) FROM PEDIDO_ITEM I' +
    '         WHERE I.PEDIDO_ID = PE.ID) AS SOMA_ITENS' +
    '  FROM PEDIDO PE' +
    '  JOIN CLIENTE C ON C.ID = PE.CLIENTE_ID' +
    ' ORDER BY PE.ID DESC';

  // Detalhe de SQL_PEDIDOS: :ID vem do pedido corrente (MasterSource/MasterFields).
  SQL_ITENS =
    'SELECT I.SEQUENCIA, I.PRODUTO_ID, P.COD_PORTAL AS PRODUTO_COD_PORTAL,' +
    '       P.DESCRICAO, I.QUANTIDADE, I.PRECO_UNITARIO, I.TOTAL_LIQUIDO' +
    '  FROM PEDIDO_ITEM I' +
    '  JOIN PRODUTO P ON P.ID = I.PRODUTO_ID' +
    ' WHERE I.PEDIDO_ID = :ID' +
    ' ORDER BY I.SEQUENCIA';

  SQL_CLIENTES =
    'SELECT ID, COD_PORTAL, NOME' +
    '  FROM CLIENTE' +
    ' %s' +
    ' ORDER BY NOME';

  SQL_PRODUTOS =
    'SELECT P.ID, P.COD_PORTAL, P.DESCRICAO,' +
    '       COALESCE(E.QTD_FISICA, 0) AS QTD_FISICA,' +
    '       COALESCE(E.QTD_RESERVADA, 0) AS QTD_RESERVADA,' +
    '       COALESCE(E.QTD_FISICA, 0) - COALESCE(E.QTD_RESERVADA, 0) AS DISPONIVEL' +
    '  FROM PRODUTO P' +
    '  LEFT JOIN ESTOQUE E ON E.PRODUTO_ID = P.ID' +
    ' %s' +
    ' ORDER BY P.ID';

  SQL_MOVIMENTOS =
    'SELECT M.ID, M.DATA_HORA, M.PRODUTO_ID || '' - '' || P.DESCRICAO AS PRODUTO,' +
    '       M.TIPO, M.QUANTIDADE, M.MOTIVO, M.FISICO_ANTERIOR, M.FISICO_POSTERIOR' +
    '  FROM MOVIMENTO_ESTOQUE M' +
    '  JOIN PRODUTO P ON P.ID = M.PRODUTO_ID' +
    ' %s' +
    ' ORDER BY M.DATA_HORA DESC, M.ID DESC';

{ Utilidades }

{ Pesquisa por texto livre: sem texto, lista tudo; com texto, procura na
  descrição (CONTAINING) e, se o texto for um número, também nos códigos
  interno e do portal. ASQL tem um %s no lugar do WHERE. }
procedure DefinirFiltro(AQuery: TFDQuery; const ASQL, ACampoTexto, ACampoId,
  ACampoCodPortal, ATexto: string);
var
  LTexto: string;
  LNumero: Integer;
  LEhNumero: Boolean;
begin
  LTexto := Trim(ATexto);
  LEhNumero := TryStrToInt(LTexto, LNumero);

  if LTexto = '' then
    AQuery.SQL.Text := Format(ASQL, [''])
  else if LEhNumero then
    AQuery.SQL.Text := Format(ASQL, [Format('WHERE %s CONTAINING :TXT OR %s = :NUM OR %s = :NUM',
      [ACampoTexto, ACampoId, ACampoCodPortal])])
  else
    AQuery.SQL.Text := Format(ASQL, [Format('WHERE %s CONTAINING :TXT', [ACampoTexto])]);

  if LTexto <> '' then
    AQuery.ParamByName('TXT').AsString := LTexto;
  if LEhNumero then
    AQuery.ParamByName('NUM').AsInteger := LNumero;
end;

{ TfrmPrincipal }

procedure TfrmPrincipal.FormCreate(Sender: TObject);
var
  LSimulacao: string;
begin
  FImportacao := TImportacaoController.Create;
  FClientes := TClienteController.Create;
  FEstoque := TEstoqueController.Create;

  // SQL fixo das consultas; clientes, produtos e movimentos recebem o SQL
  // (com o filtro) a cada carga.
  qryTentativas.SQL.Text := SQL_TENTATIVAS;
  qryPedidos.SQL.Text := SQL_PEDIDOS;
  qryItens.SQL.Text := SQL_ITENS;

  pgcPrincipal.ActivePage := tsImportacao;
  if TConfig.Instancia.SimulacaoAtiva then
    LSimulacao := 'ativas (pasta simulacao)'
  else
    LSimulacao := 'desativadas';
  sbStatus.SimpleText := Format('  Banco: %s     Portal: %s     Respostas simuladas: %s',
    [dmConexao.DescricaoBanco, TConfig.Instancia.PortalUrlBase, LSimulacao]);
  Avisar(pnlResultado, lblResultado,
    'Informe o número do pedido no portal e clique em "Importar pedido".', taNeutro);
  Avisar(pnlClientesAviso, lblClientesAviso,
    'Pesquise por nome, código interno ou código do portal.', taNeutro);
  Avisar(pnlEstoqueAviso, lblEstoqueAviso,
    'Pesquise por código interno, código do portal ou descrição. Disponível = físico - reservado.', taNeutro);
end;

procedure TfrmPrincipal.FormDestroy(Sender: TObject);
begin
  FEstoque.Free;
  FClientes.Free;
  FImportacao.Free;
end;

procedure TfrmPrincipal.FormShow(Sender: TObject);
begin
  CarregarTentativas;
  edtNumeroPedido.SetFocus;
end;

procedure TfrmPrincipal.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := not FImportacao.EmExecucao;
  if not CanClose then
    MessageDlg('Aguarde o término da importação em andamento.', mtInformation, [mbOK], 0);
end;

procedure TfrmPrincipal.pgcPrincipalChange(Sender: TObject);
begin
  if pgcPrincipal.ActivePage = tsImportacao then
    CarregarTentativas
  else if pgcPrincipal.ActivePage = tsPedidos then
    CarregarPedidos
  else if pgcPrincipal.ActivePage = tsClientes then
    CarregarClientes
  else if pgcPrincipal.ActivePage = tsEstoque then
    CarregarProdutos;
end;

procedure TfrmPrincipal.qryAfterOpen(DataSet: TDataSet);
var
  LCampo: TField;
begin
  // Formatação de exibição comum a todas as consultas da tela.
  for LCampo in DataSet.Fields do
    if (LCampo is TBCDField) or (LCampo is TFMTBCDField) or (LCampo is TFloatField) then
      TNumericField(LCampo).DisplayFormat := FORMATO_MOEDA
    else if LCampo is TSQLTimeStampField then
      TSQLTimeStampField(LCampo).DisplayFormat := FORMATO_DATA_HORA
    else if LCampo is TDateTimeField then
      TDateTimeField(LCampo).DisplayFormat := FORMATO_DATA_HORA;
end;

procedure TfrmPrincipal.Reabrir(AQuery: TFDQuery; const ACampoChave: string;
  const AChave: Variant);
begin
  AQuery.DisableControls;
  try
    AQuery.Close;
    AQuery.Open;
    if not VarIsNull(AChave) then
      AQuery.Locate(ACampoChave, AChave, []);
  finally
    AQuery.EnableControls;
  end;
end;

procedure TfrmPrincipal.Avisar(APainel: TPanel; ALabel: TLabel; const ATexto: string;
  const ATipo: TTipoAviso);
begin
  APainel.Color := COR_FUNDO[ATipo];
  ALabel.Font.Color := COR_TEXTO[ATipo];
  ALabel.Caption := ATexto;
end;

function TfrmPrincipal.TipoAvisoDoStatus(const AStatus: TStatusTentativa): TTipoAviso;
begin
  case AStatus of
    stImportado: Result := taSucesso;
    stJaImportado, stEmAndamento: Result := taNeutro;
    stRejeitadoCadastro, stEstoqueInsuficiente, stNaoEncontrado: Result := taAtencao;
  else
    Result := taErro;
  end;
end;

{ ---------------- Importação e histórico ---------------- }

procedure TfrmPrincipal.CarregarTentativas(const ASelecionarId: Integer);
var
  LChave: Variant;
begin
  LChave := Null;
  if ASelecionarId > 0 then
    LChave := ASelecionarId
  else if qryTentativas.Active and not qryTentativas.IsEmpty then
    LChave := qryTentativas.FieldByName('ID').AsInteger;

  Reabrir(qryTentativas, 'ID', LChave);
  lblHistorico.Caption := Format('Histórico de tentativas (%d)', [qryTentativas.RecordCount]);
  AtualizarAcoesHistorico;
end;

function TfrmPrincipal.TentativaSelecionada(out ATentativa: TTentativa): Boolean;
begin
  ATentativa := Default(TTentativa);
  Result := qryTentativas.Active and not qryTentativas.IsEmpty;
  if not Result then
    Exit;
  ATentativa.Id := qryTentativas.FieldByName('ID').AsInteger;
  ATentativa.CodPedidoPortal := qryTentativas.FieldByName('COD_PEDIDO_PORTAL').AsInteger;
  ATentativa.Inicio := qryTentativas.FieldByName('INICIO').AsDateTime;
  if not qryTentativas.FieldByName('FIM').IsNull then
    ATentativa.Fim := qryTentativas.FieldByName('FIM').AsDateTime;
  ATentativa.Status := TStatusTentativa.DeCodigo(qryTentativas.FieldByName('STATUS').AsString);
  ATentativa.Mensagem := qryTentativas.FieldByName('MENSAGEM').AsString;
  ATentativa.TentativaOrigemId := qryTentativas.FieldByName('TENTATIVA_ORIGEM_ID').AsInteger;
end;

procedure TfrmPrincipal.AtualizarAcoesHistorico;
var
  LTentativa: TTentativa;
  LSelecionada: Boolean;
begin
  LSelecionada := TentativaSelecionada(LTentativa);
  if LSelecionada then
    mmoMensagem.Text := Format('Tentativa %d — %s (%s)', [LTentativa.Id,
      LTentativa.Status.Codigo, LTentativa.Status.Descricao]) + sLineBreak + LTentativa.Mensagem
  else
    mmoMensagem.Text := 'Selecione uma tentativa para ver a mensagem completa e as ações disponíveis.';

  btnTentarNovamente.Enabled := LSelecionada and not FImportacao.EmExecucao and
    FImportacao.PodeTentarNovamente(LTentativa);
  btnCadastrarClienteRejeicao.Enabled := LSelecionada and (FImportacao.ClienteAusente(LTentativa) > 0);
  btnVerPedido.Enabled := LSelecionada and (LTentativa.Status in [stImportado, stJaImportado]);
end;

procedure TfrmPrincipal.qryTentativasAfterScroll(DataSet: TDataSet);
begin
  if Assigned(FImportacao) then
    AtualizarAcoesHistorico;
end;

procedure TfrmPrincipal.grdTentativasDrawColumnCell(Sender: TObject; const Rect: TRect;
  DataCol: Integer; Column: TColumn; State: TGridDrawState);
var
  LGrade: TDBGrid;
begin
  // O desenho padrão já foi feito; só a coluna Resultado é repintada, em cor
  // conforme o status (exceto na linha selecionada, que mantém o destaque).
  LGrade := TDBGrid(Sender);
  if (Column.FieldName = 'STATUS') and not (gdSelected in State) and (Column.Field <> nil) then
  begin
    LGrade.Canvas.Font.Color :=
      COR_TEXTO[TipoAvisoDoStatus(TStatusTentativa.DeCodigo(Column.Field.AsString))];
    LGrade.Canvas.Font.Style := [fsBold];
    LGrade.Canvas.FillRect(Rect);
    LGrade.DefaultDrawColumnCell(Rect, DataCol, Column, State);
  end;
end;

procedure TfrmPrincipal.edtNumeroPedidoKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
  begin
    Key := #0;
    IniciarImportacao;
  end;
end;

procedure TfrmPrincipal.btnImportarClick(Sender: TObject);
begin
  IniciarImportacao;
end;

procedure TfrmPrincipal.DefinirOcupado(const AOcupado: Boolean);
begin
  btnImportar.Enabled := not AOcupado;
  edtNumeroPedido.Enabled := not AOcupado;
  if AOcupado then
    Screen.Cursor := crAppStart
  else
    Screen.Cursor := crDefault;
  AtualizarAcoesHistorico;
end;

procedure TfrmPrincipal.IniciarImportacao;
var
  LCod: Integer;
begin
  if not TryStrToInt(Trim(edtNumeroPedido.Text), LCod) or (LCod <= 0) then
  begin
    Avisar(pnlResultado, lblResultado, 'Informe um número de pedido inteiro positivo.', taErro);
    edtNumeroPedido.SetFocus;
    Exit;
  end;

  if FImportacao.ModoSimulado(LCod) then
    lblModo.Caption := Format('Pedido %d: resposta simulada (simulacao\pedido_%d.json)', [LCod, LCod])
  else
    lblModo.Caption := 'Consultando o portal: ' + TConfig.Instancia.PortalUrlBase;

  Avisar(pnlResultado, lblResultado, Format('Importando o pedido %d...', [LCod]), taNeutro);
  FImportacao.Importar(LCod, AoConcluirImportacao, AoFalharImportacao);
  DefinirOcupado(True);
end;

procedure TfrmPrincipal.btnTentarNovamenteClick(Sender: TObject);
var
  LTentativa: TTentativa;
begin
  if not TentativaSelecionada(LTentativa) then
    Exit;
  Avisar(pnlResultado, lblResultado, Format('Reprocessando o pedido %d (tentativa de origem %d)...',
    [LTentativa.CodPedidoPortal, LTentativa.Id]), taNeutro);
  FImportacao.TentarNovamente(LTentativa, AoConcluirImportacao, AoFalharImportacao);
  DefinirOcupado(True);
end;

procedure TfrmPrincipal.AoConcluirImportacao(AResultado: TResultadoImportacao);
var
  LTexto: string;
begin
  DefinirOcupado(False);
  LTexto := Format('[%s] Tentativa %d: %s', [AResultado.Status.Codigo, AResultado.TentativaId,
    AResultado.Mensagem]);
  Avisar(pnlResultado, lblResultado, LTexto, TipoAvisoDoStatus(AResultado.Status));
  CarregarTentativas(AResultado.TentativaId);
end;

procedure TfrmPrincipal.AoFalharImportacao(AErro: string);
begin
  DefinirOcupado(False);
  Avisar(pnlResultado, lblResultado, 'Não foi possível concluir a importação: ' + AErro, taErro);
  CarregarTentativas;
end;

procedure TfrmPrincipal.btnCadastrarClienteRejeicaoClick(Sender: TObject);
var
  LTentativa: TTentativa;
begin
  if TentativaSelecionada(LTentativa) then
    AbrirCadastroCliente(FImportacao.ClienteAusente(LTentativa));
end;

procedure TfrmPrincipal.btnVerPedidoClick(Sender: TObject);
var
  LTentativa: TTentativa;
begin
  if not TentativaSelecionada(LTentativa) then
    Exit;
  pgcPrincipal.ActivePage := tsPedidos;
  CarregarPedidos(LTentativa.CodPedidoPortal);
end;

procedure TfrmPrincipal.btnAtualizarHistoricoClick(Sender: TObject);
begin
  CarregarTentativas;
end;

{ ---------------- Pedidos ---------------- }

procedure TfrmPrincipal.CarregarPedidos(const ASelecionarCodPortal: Integer);
var
  LChave: Variant;
begin
  LChave := Null;
  if ASelecionarCodPortal > 0 then
    LChave := ASelecionarCodPortal
  else if qryPedidos.Active and not qryPedidos.IsEmpty then
    LChave := qryPedidos.FieldByName('COD_PORTAL').AsInteger;

  // Os itens (qryItens) acompanham o pedido corrente pelo vínculo mestre-detalhe.
  Reabrir(qryPedidos, 'COD_PORTAL', LChave);
  if not qryItens.Active then
    qryItens.Open;
  lblPedidos.Caption := Format('Pedidos importados (%d)', [qryPedidos.RecordCount]);
  qryPedidosAfterScroll(qryPedidos);
end;

procedure TfrmPrincipal.qryPedidosAfterScroll(DataSet: TDataSet);
begin
  if DataSet.IsEmpty then
  begin
    lblItens.Caption := 'Itens do pedido';
    lblTotalPedido.Caption := '';
    Exit;
  end;
  lblItens.Caption := Format('Itens do pedido %d do portal  ·  venda interna nº %d  ·  cliente %s (portal %d)',
    [DataSet.FieldByName('COD_PORTAL').AsInteger, DataSet.FieldByName('ID').AsInteger,
     DataSet.FieldByName('CLIENTE').AsString, DataSet.FieldByName('CLIENTE_COD_PORTAL').AsInteger]);
  lblTotalPedido.Caption := Format('Total do pedido: %s     (soma dos valores líquidos dos itens: %s)',
    [FormatCurr(FORMATO_MOEDA, DataSet.FieldByName('TOTAL_LIQUIDO').AsCurrency),
     FormatCurr(FORMATO_MOEDA, DataSet.FieldByName('SOMA_ITENS').AsCurrency)]);
end;

procedure TfrmPrincipal.btnAtualizarPedidosClick(Sender: TObject);
begin
  CarregarPedidos;
end;

{ ---------------- Clientes ---------------- }

procedure TfrmPrincipal.CarregarClientes(const ASelecionarId: Integer);
var
  LChave: Variant;
begin
  LChave := Null;
  if ASelecionarId > 0 then
    LChave := ASelecionarId;
  qryClientes.Close;
  DefinirFiltro(qryClientes, SQL_CLIENTES, 'NOME', 'ID', 'COD_PORTAL', edtBuscaCliente.Text);
  Reabrir(qryClientes, 'ID', LChave);
end;

procedure TfrmPrincipal.AbrirCadastroCliente(const ACodPortal: Integer);
var
  LCliente: TCliente;
  LMensagem: string;
begin
  if TfrmClienteCadastro.Executar(FClientes, ACodPortal, LCliente, LMensagem) then
  begin
    pgcPrincipal.ActivePage := tsClientes;
    edtBuscaCliente.Text := '';
    CarregarClientes(LCliente.Id);
    Avisar(pnlClientesAviso, lblClientesAviso, LMensagem +
      ' Para reprocessar uma venda rejeitada, selecione a rejeição no histórico e use "Tentar novamente".',
      taSucesso);
  end;
end;

procedure TfrmPrincipal.btnBuscarClienteClick(Sender: TObject);
begin
  CarregarClientes;
end;

procedure TfrmPrincipal.btnNovoClienteClick(Sender: TObject);
begin
  AbrirCadastroCliente(0);
end;

procedure TfrmPrincipal.edtBuscaClienteKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
  begin
    Key := #0;
    CarregarClientes;
  end;
end;

{ ---------------- Estoque ---------------- }

procedure TfrmPrincipal.CarregarProdutos(const ASelecionarId: Integer);
var
  LChave: Variant;
begin
  LChave := Null;
  if ASelecionarId > 0 then
    LChave := ASelecionarId
  else if ProdutoSelecionadoId > 0 then
    LChave := ProdutoSelecionadoId;

  qryProdutos.Close;
  DefinirFiltro(qryProdutos, SQL_PRODUTOS, 'P.DESCRICAO', 'P.ID', 'P.COD_PORTAL', edtBuscaProduto.Text);
  Reabrir(qryProdutos, 'ID', LChave);
  CarregarMovimentos;
end;

function TfrmPrincipal.ProdutoSelecionadoId: Integer;
begin
  if qryProdutos.Active and not qryProdutos.IsEmpty then
    Result := qryProdutos.FieldByName('ID').AsInteger
  else
    Result := 0;
end;

procedure TfrmPrincipal.CarregarMovimentos;
var
  LProdutoId: Integer;
begin
  LProdutoId := 0;
  if not chkTodosMovimentos.Checked and (ProdutoSelecionadoId > 0) then
  begin
    LProdutoId := ProdutoSelecionadoId;
    lblMovimentos.Caption := Format('Movimentos do produto %d - %s',
      [LProdutoId, qryProdutos.FieldByName('DESCRICAO').AsString]);
  end
  else
    lblMovimentos.Caption := 'Movimentos de todos os produtos';

  btnEntrada.Enabled := ProdutoSelecionadoId > 0;
  btnSaida.Enabled := btnEntrada.Enabled;

  qryMovimentos.Close;
  if LProdutoId > 0 then
  begin
    qryMovimentos.SQL.Text := Format(SQL_MOVIMENTOS, ['WHERE M.PRODUTO_ID = :PRODUTO_ID']);
    qryMovimentos.ParamByName('PRODUTO_ID').AsInteger := LProdutoId;
  end
  else
    qryMovimentos.SQL.Text := Format(SQL_MOVIMENTOS, ['']);
  qryMovimentos.Open;
end;

procedure TfrmPrincipal.qryProdutosAfterScroll(DataSet: TDataSet);
begin
  // Durante a reabertura (controles desabilitados) os movimentos são
  // recarregados uma única vez, ao final, por CarregarProdutos.
  if not DataSet.ControlsDisabled then
    CarregarMovimentos;
end;

procedure TfrmPrincipal.btnBuscarProdutoClick(Sender: TObject);
begin
  CarregarProdutos;
end;

procedure TfrmPrincipal.edtBuscaProdutoKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
  begin
    Key := #0;
    CarregarProdutos;
  end;
end;

procedure TfrmPrincipal.chkTodosMovimentosClick(Sender: TObject);
begin
  CarregarMovimentos;
end;

procedure TfrmPrincipal.AbrirAjuste(const ATipo: TTipoMovimento);
var
  LProduto: TProdutoEstoque;
  LMensagem: string;
begin
  // Relê o produto para abrir a tela com o saldo confirmado mais recente.
  if (ProdutoSelecionadoId = 0) or not FEstoque.ObterProduto(ProdutoSelecionadoId, LProduto) then
  begin
    Avisar(pnlEstoqueAviso, lblEstoqueAviso, 'Selecione um produto.', taAtencao);
    Exit;
  end;
  if TfrmAjusteEstoque.Executar(FEstoque, LProduto, ATipo, LMensagem) then
    Avisar(pnlEstoqueAviso, lblEstoqueAviso, Format('Produto %d: %s', [LProduto.Id, LMensagem]), taSucesso);
  CarregarProdutos(LProduto.Id);
end;

procedure TfrmPrincipal.btnEntradaClick(Sender: TObject);
begin
  AbrirAjuste(tmEntrada);
end;

procedure TfrmPrincipal.btnSaidaClick(Sender: TObject);
begin
  AbrirAjuste(tmSaida);
end;

end.
