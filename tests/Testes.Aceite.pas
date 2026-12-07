unit Testes.Aceite;

{ CA01 a CA07 em sequência, como no roteiro da interface: cada caso depende do
  estado deixado pelo anterior (o banco volta à carga inicial só no início da
  fixture). O pedido 1 vem de tests\simulacao\pedido_1.json, cópia da resposta
  real da DummyJSON, para o teste não depender da internet. }

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  Model.Entidades, Model.Servico.Importacao;

type
  [TestFixture]
  TTestesAceite = class
  private
    FTentativaCA01: Integer;
  public
    [SetupFixture]
    procedure Preparar;

    [Test]
    procedure CA01_EstoqueInsuficienteSemGravarNada;
    [Test]
    procedure CA02_EntradaDeDuasUnidades;
    [Test]
    procedure CA03_TentarNovamenteImporta;
    [Test]
    procedure CA04_PedidoConfereComOPortal;
    [Test]
    procedure CA05_MesmoNumeroJaImportado;
    [Test]
    procedure CA06_SaidaRecusadaEDepoisEfetivada;
    [Test]
    procedure CA07_DadosPersistidos;
  end;

implementation

uses
  FireDAC.Comp.Client,
  Model.Conexao, Model.DAO.Pedido, Model.Portal.Cliente, Model.Servico.Estoque,
  Testes.Ambiente;

{ TTestesAceite }

procedure TTestesAceite.Preparar;
begin
  TAmbiente.Preparar;
  TAmbiente.ReiniciarDados;
end;

procedure TTestesAceite.CA01_EstoqueInsuficienteSemGravarNada;
var
  R: TResultadoImportacao;
begin
  R := TAmbiente.Importar(1);
  FTentativaCA01 := R.TentativaId;
  Assert.AreEqual(stEstoqueInsuficiente.Codigo, R.Status.Codigo, R.Mensagem);
  Assert.IsTrue(R.Mensagem.Contains('Produto 501') and R.Mensagem.Contains('solicitado 4, disponível 3'),
    'Identifica produto 501, solicitado 4 e disponível 3: ' + R.Mensagem);
  Assert.IsFalse(R.Mensagem.Contains('Produto 502') or R.Mensagem.Contains('Produto 503'),
    'Única pendência é o produto 501');
  Assert.AreEqual(0, TAmbiente.Escalar('SELECT COUNT(*) FROM PEDIDO'), 'Nenhum pedido');
  Assert.AreEqual(0, TAmbiente.Escalar('SELECT COUNT(*) FROM PEDIDO_ITEM'), 'Nenhum item');
  Assert.AreEqual(0, TAmbiente.Escalar('SELECT SUM(QTD_RESERVADA) FROM ESTOQUE'), 'Nenhuma reserva');
end;

procedure TTestesAceite.CA02_EntradaDeDuasUnidades;
var
  LAjuste: TResultadoAjuste;
  LFisica, LReservada: Integer;
begin
  LAjuste := TAmbiente.Movimentar(501, tmEntrada, 2, 'Reposição para o pedido 1');
  TAmbiente.Saldo(501, LFisica, LReservada);
  Assert.IsTrue(LAjuste.Sucesso, LAjuste.Mensagem);
  Assert.AreEqual(5, LFisica, 'Físico 5');
  Assert.AreEqual(5, LFisica - LReservada, 'Disponível 5');
  Assert.AreEqual(1, TAmbiente.Escalar('SELECT COUNT(*) FROM MOVIMENTO_ESTOQUE WHERE PRODUTO_ID = 501 ' +
    'AND TIPO = ''ENTRADA'' AND QUANTIDADE = 2 AND FISICO_ANTERIOR = 3 AND FISICO_POSTERIOR = 5 ' +
    'AND MOTIVO <> ''''') , 'Movimento com motivo e saldos anterior (3) e posterior (5)');
end;

procedure TTestesAceite.CA03_TentarNovamenteImporta;
var
  R: TResultadoImportacao;
  LFisica, LReservada: Integer;
begin
  Assert.IsTrue(FTentativaCA01 > 0, 'Depende do CA01');
  R := TAmbiente.Importar(1, FTentativaCA01);
  Assert.AreEqual(stImportado.Codigo, R.Status.Codigo, R.Mensagem);
  Assert.AreEqual(FTentativaCA01, TAmbiente.Escalar('SELECT TENTATIVA_ORIGEM_ID FROM IMPORTACAO_TENTATIVA ' +
    'WHERE ID = ' + R.TentativaId.ToString), 'Nova tentativa vinculada à original');
  Assert.AreEqual(1, TAmbiente.Escalar('SELECT COUNT(*) FROM IMPORTACAO_TENTATIVA WHERE ID = ' +
    FTentativaCA01.ToString + ' AND STATUS = ''ESTOQUE_INSUFICIENTE'''), 'Original preservada');
  TAmbiente.Saldo(501, LFisica, LReservada);
  Assert.AreEqual(5, LFisica, '501: físico 5');
  Assert.AreEqual(4, LReservada, '501: reservado 4');
  Assert.AreEqual(3, TAmbiente.Reservado(502), '502: reservado 3');
  Assert.AreEqual(3, TAmbiente.Reservado(503), '503: reservado 3');
  Assert.AreEqual(2, TAmbiente.Reservado(504), '504: reservado 2');
end;

procedure TTestesAceite.CA04_PedidoConfereComOPortal;
var
  LPortal: TRetornoPortal;
  LDAO: TPedidoDAO;
  LPedido: TPedido;
  LItens: TArray<TPedidoItem>;
  LSoma: Currency;
  I: Integer;
begin
  LPortal := TPortalServico.Instancia.ConsultarPedido(1);
  Assert.AreEqual(Ord(rpSucesso), Ord(LPortal.Resultado), LPortal.Detalhe);

  LDAO := TPedidoDAO.Create(TAmbiente.Conexao);
  try
    Assert.IsTrue(LDAO.BuscarPorCodPortal(1, LPedido), 'Pedido 1 encontrado');
    LItens := LDAO.ListarItens(LPedido.Id);
  finally
    LDAO.Free;
  end;

  Assert.AreEqual(1001, LPedido.ClienteId, 'Cliente interno 1001');
  Assert.AreEqual(1, LPedido.ClienteCodPortal, 'Cliente do portal 1');
  Assert.AreEqual(Length(LPortal.Pedido.Itens), Length(LItens), 'Quantidade de itens');
  LSoma := 0;
  for I := 0 to High(LItens) do
  begin
    Assert.AreEqual(I + 1, LItens[I].Sequencia, 'Itens numerados a partir de 1');
    Assert.AreEqual(LPortal.Pedido.Itens[I].ProdutoCodPortal, LItens[I].ProdutoCodPortal);
    Assert.AreEqual(LPortal.Pedido.Itens[I].Quantidade, LItens[I].Quantidade);
    Assert.AreEqual<Currency>(LPortal.Pedido.Itens[I].PrecoUnitario, LItens[I].PrecoUnitario);
    Assert.AreEqual<Currency>(LPortal.Pedido.Itens[I].TotalLiquido, LItens[I].TotalLiquido);
    LSoma := LSoma + LItens[I].TotalLiquido;
  end;
  Assert.AreEqual<Currency>(LSoma, LPedido.TotalLiquido, 'Total = soma dos valores líquidos');
  Assert.AreEqual<Currency>(11510.81, LPedido.TotalLiquido, 'Total do pedido 1');
end;

procedure TTestesAceite.CA05_MesmoNumeroJaImportado;
var
  R: TResultadoImportacao;
begin
  R := TAmbiente.Importar(1);
  Assert.AreEqual(stJaImportado.Codigo, R.Status.Codigo, R.Mensagem);
  Assert.AreEqual(1, TAmbiente.Escalar('SELECT COUNT(*) FROM PEDIDO WHERE COD_PORTAL = 1'), 'Uma única venda');
  Assert.AreEqual(4, TAmbiente.Escalar('SELECT COUNT(*) FROM PEDIDO_ITEM I JOIN PEDIDO P ' +
    'ON P.ID = I.PEDIDO_ID WHERE P.COD_PORTAL = 1'), 'Mesmos itens');
  Assert.AreEqual(4, TAmbiente.Reservado(501), 'Mesmas reservas');
end;

procedure TTestesAceite.CA06_SaidaRecusadaEDepoisEfetivada;
var
  LAjuste: TResultadoAjuste;
  LFisica, LReservada: Integer;
begin
  LAjuste := TAmbiente.Movimentar(501, tmSaida, 2, 'Avaria');
  Assert.IsFalse(LAjuste.Sucesso, 'Primeira saída recusada');
  Assert.IsTrue(LAjuste.Mensagem.Contains('solicitada: 2') and
    LAjuste.Mensagem.Contains('Disponível no momento: 1'), LAjuste.Mensagem);

  LAjuste := TAmbiente.Movimentar(501, tmSaida, 1, 'Avaria');
  Assert.IsTrue(LAjuste.Sucesso, LAjuste.Mensagem);
  TAmbiente.Saldo(501, LFisica, LReservada);
  Assert.AreEqual(4, LFisica, 'Físico 4');
  Assert.AreEqual(4, LReservada, 'Reservas preservadas');
  Assert.AreEqual(1, TAmbiente.Escalar('SELECT COUNT(*) FROM MOVIMENTO_ESTOQUE WHERE TIPO = ''SAIDA'''),
    'Apenas uma saída registrada');
end;

procedure TTestesAceite.CA07_DadosPersistidos;
var
  LConexao: TFDConnection;

  function Contar(const ATabela: string): Integer;
  begin
    Result := LConexao.ExecSQLScalar('SELECT COUNT(*) FROM ' + ATabela);
  end;

begin
  // Uma conexão nova enxerga só o que foi confirmado, como a aplicação reaberta.
  LConexao := dmConexao.NovaConexao;
  try
    Assert.AreEqual(1, Contar('PEDIDO'), 'Pedido');
    Assert.AreEqual(2, Contar('MOVIMENTO_ESTOQUE'), 'Dois movimentos');
    Assert.AreEqual(3, Contar('IMPORTACAO_TENTATIVA'), 'Três tentativas');
    Assert.AreEqual(4, Integer(LConexao.ExecSQLScalar(
      'SELECT QTD_RESERVADA FROM ESTOQUE WHERE PRODUTO_ID = 501')), 'Saldo do 501');
  finally
    LConexao.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesAceite);

end.
