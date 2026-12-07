unit Testes.Falhas;

{ CA08 a CA11: falhas do portal, cadastros ausentes e falha de gravação.
  Cada caso começa da carga inicial e usa os cenários de bin\simulacao. }

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  Model.Entidades, Model.Servico.Importacao;

type
  [TestFixture]
  TTestesFalhas = class
  public
    [SetupFixture]
    procedure Preparar;
    [Setup]
    procedure ReiniciarDados;

    [Test]
    procedure CA08a_RenovacaoAceitaMesmaTentativaImporta;
    [Test]
    procedure CA08b_RenovacaoRecusadaNaoGravaNada;
    [Test]
    procedure CA09a_PedidoNaoEncontrado;
    [Test]
    procedure CA09b_ApiIndisponivel;
    [Test]
    procedure CA10a_ProdutoSemCadastroRejeitaOPedidoInteiro;
    [Test]
    procedure CA10b_ProdutoCadastradoTentarNovamenteImporta;
    [Test]
    procedure CA10c_ClienteSemCadastroRejeita;
    [Test]
    procedure CA10d_e_f_CadastrarClienteDuplicidadeETentarNovamente;
    [Test]
    procedure CA11_FalhaNoSegundoItemDesfazTudo;
    [Test]
    procedure TokensESenhaNaoAparecemNoHistorico;
  end;

implementation

uses
  Model.Config, Model.Servico.Cliente, Testes.Ambiente;

{ TTestesFalhas }

procedure TTestesFalhas.Preparar;
begin
  TAmbiente.Preparar;
end;

procedure TTestesFalhas.ReiniciarDados;
begin
  TAmbiente.ReiniciarDados;
end;

procedure TTestesFalhas.CA08a_RenovacaoAceitaMesmaTentativaImporta;
var
  R: TResultadoImportacao;
begin
  R := TAmbiente.Importar(9081);
  Assert.AreEqual(stImportado.Codigo, R.Status.Codigo, R.Mensagem);
  Assert.AreEqual(1, TAmbiente.Escalar('SELECT COUNT(*) FROM IMPORTACAO_TENTATIVA WHERE COD_PEDIDO_PORTAL = 9081'),
    'Uma única tentativa: a busca foi repetida dentro dela');
end;

procedure TTestesFalhas.CA08b_RenovacaoRecusadaNaoGravaNada;
var
  R: TResultadoImportacao;
begin
  R := TAmbiente.Importar(9082);
  Assert.AreEqual(stFalhaAutenticacao.Codigo, R.Status.Codigo, R.Mensagem);
  Assert.IsTrue(R.Mensagem.Contains('refresh'), 'Informa a etapa: ' + R.Mensagem);
  Assert.AreEqual(0, TAmbiente.Escalar('SELECT COUNT(*) FROM PEDIDO'), 'Nenhum pedido');
  Assert.AreEqual(0, TAmbiente.Escalar('SELECT SUM(QTD_RESERVADA) FROM ESTOQUE'), 'Saldos preservados');
end;

procedure TTestesFalhas.CA09a_PedidoNaoEncontrado;
var
  R: TResultadoImportacao;
begin
  R := TAmbiente.Importar(9091);
  Assert.AreEqual(stNaoEncontrado.Codigo, R.Status.Codigo, R.Mensagem);
  Assert.IsTrue(R.Mensagem.Contains('9091'), 'Informa o número consultado: ' + R.Mensagem);
end;

procedure TTestesFalhas.CA09b_ApiIndisponivel;
var
  R: TResultadoImportacao;
begin
  R := TAmbiente.Importar(9092);
  Assert.AreEqual(stFalhaApi.Codigo, R.Status.Codigo, R.Mensagem);
  Assert.IsTrue(R.Mensagem.Contains('9092') and R.Mensagem.Contains('503'),
    'Informa o pedido e a causa: ' + R.Mensagem);
  Assert.IsTrue(R.Status.PermiteReprocessar, 'Pode ser reprocessada');
end;

procedure TTestesFalhas.CA10a_ProdutoSemCadastroRejeitaOPedidoInteiro;
var
  R: TResultadoImportacao;
begin
  R := TAmbiente.Importar(9101);
  Assert.AreEqual(stRejeitadoCadastro.Codigo, R.Status.Codigo, R.Mensagem);
  Assert.IsTrue(R.Mensagem.Contains('9101') and R.Mensagem.Contains('9999'), R.Mensagem);
  Assert.AreEqual(0, TAmbiente.Escalar('SELECT COUNT(*) FROM PRODUTO WHERE COD_PORTAL = 9999'),
    'Produto continua sem cadastro');
  Assert.AreEqual(0, TAmbiente.Escalar('SELECT COUNT(*) FROM PEDIDO'), 'Nada gravado');
  Assert.AreEqual(0, TAmbiente.Reservado(502), 'Nem para o produto conhecido');
end;

procedure TTestesFalhas.CA10b_ProdutoCadastradoTentarNovamenteImporta;
var
  R, LRejeicao: TResultadoImportacao;
begin
  LRejeicao := TAmbiente.Importar(9101);
  Assert.AreEqual(stRejeitadoCadastro.Codigo, LRejeicao.Status.Codigo, LRejeicao.Mensagem);

  // Mesmo conteúdo de sql\testes\ca10b_cadastrar_produto_9999.sql
  TAmbiente.Executar('INSERT INTO PRODUTO (ID, COD_PORTAL, DESCRICAO) VALUES (3999, 9999, ''Produto de teste 9999'')');
  TAmbiente.Executar('INSERT INTO ESTOQUE (PRODUTO_ID, QTD_FISICA, QTD_RESERVADA) VALUES (3999, 10, 0)');

  R := TAmbiente.Importar(9101, LRejeicao.TentativaId);
  Assert.AreEqual(stImportado.Codigo, R.Status.Codigo, R.Mensagem);
  Assert.AreEqual(LRejeicao.TentativaId, TAmbiente.Escalar('SELECT TENTATIVA_ORIGEM_ID FROM ' +
    'IMPORTACAO_TENTATIVA WHERE ID = ' + R.TentativaId.ToString), 'Vinculada à rejeição');
  Assert.AreEqual(2, TAmbiente.Escalar('SELECT COUNT(*) FROM PEDIDO_ITEM I JOIN PEDIDO P ' +
    'ON P.ID = I.PEDIDO_ID WHERE P.COD_PORTAL = 9101'), 'Dois itens');
  Assert.AreEqual(2, TAmbiente.Reservado(3999), 'Reserva do produto 9999');
  Assert.AreEqual(1, TAmbiente.Reservado(502), 'Reserva do produto 113');
  Assert.AreEqual(1, TAmbiente.Escalar('SELECT COUNT(*) FROM IMPORTACAO_TENTATIVA WHERE ID = ' +
    LRejeicao.TentativaId.ToString + ' AND STATUS = ''REJEITADO_CADASTRO'''), 'Rejeição permanece no histórico');
end;

procedure TTestesFalhas.CA10c_ClienteSemCadastroRejeita;
var
  R: TResultadoImportacao;
begin
  R := TAmbiente.Importar(9103);
  Assert.AreEqual(stRejeitadoCadastro.Codigo, R.Status.Codigo, R.Mensagem);
  Assert.IsTrue(R.Mensagem.Contains('9103'), R.Mensagem);
  Assert.AreEqual(9999, R.ClienteAusenteCodPortal, 'Oferece "Cadastrar cliente" com o código 9999');
  Assert.AreEqual(9999, ClienteAusenteDaMensagem(R.Mensagem), 'Código recuperável pelo histórico');
  Assert.AreEqual(0, TAmbiente.Escalar('SELECT COUNT(*) FROM PEDIDO'), 'Nada gravado');
  Assert.AreEqual(0, TAmbiente.Reservado(502), 'Saldos preservados');
end;

procedure TTestesFalhas.CA10d_e_f_CadastrarClienteDuplicidadeETentarNovamente;
var
  R, LRejeicao: TResultadoImportacao;
  LCadastro: TResultadoCadastro;
  LClienteId: Integer;
begin
  LRejeicao := TAmbiente.Importar(9103);
  Assert.AreEqual(stRejeitadoCadastro.Codigo, LRejeicao.Status.Codigo, LRejeicao.Mensagem);

  // CA10d
  LCadastro := TAmbiente.CadastrarCliente(9999, 'Distribuidora de Teste');
  Assert.IsTrue(LCadastro.Sucesso, LCadastro.Mensagem);
  LClienteId := LCadastro.Cliente.Id;
  Assert.IsTrue(LClienteId > 0, 'Código interno gerado');
  Assert.AreEqual(1, TAmbiente.Escalar('SELECT COUNT(*) FROM IMPORTACAO_TENTATIVA WHERE ID = ' +
    LRejeicao.TentativaId.ToString + ' AND STATUS = ''REJEITADO_CADASTRO'''), 'Tentativa original continua rejeitada');

  // CA10e
  LCadastro := TAmbiente.CadastrarCliente(9999, 'Outro nome');
  Assert.IsFalse(LCadastro.Sucesso, 'Duplicidade recusada');
  Assert.IsTrue(LCadastro.Mensagem.Contains('já está em uso'), LCadastro.Mensagem);
  Assert.AreEqual(1, TAmbiente.Escalar('SELECT COUNT(*) FROM CLIENTE WHERE COD_PORTAL = 9999'), 'Um único cliente 9999');
  Assert.AreEqual(1, TAmbiente.Escalar('SELECT COUNT(*) FROM CLIENTE WHERE COD_PORTAL = 9999 ' +
    'AND NOME = ''Distribuidora de Teste'''), 'Nome preservado');

  // CA10f
  R := TAmbiente.Importar(9103, LRejeicao.TentativaId);
  Assert.AreEqual(stImportado.Codigo, R.Status.Codigo, R.Mensagem);
  Assert.AreEqual(LRejeicao.TentativaId, TAmbiente.Escalar('SELECT TENTATIVA_ORIGEM_ID FROM ' +
    'IMPORTACAO_TENTATIVA WHERE ID = ' + R.TentativaId.ToString), 'Referencia a rejeição original');
  Assert.AreEqual(LClienteId, TAmbiente.Escalar('SELECT CLIENTE_ID FROM PEDIDO WHERE COD_PORTAL = 9103'),
    'Pedido aponta para o cliente criado');
  Assert.AreEqual(1, TAmbiente.Reservado(502), 'Uma unidade do produto 502 reservada');
end;

procedure TTestesFalhas.CA11_FalhaNoSegundoItemDesfazTudo;
var
  R: TResultadoImportacao;
begin
  // Mesmo efeito de sql\testes\ca11_ativar_falha.sql
  TAmbiente.Executar('CREATE EXCEPTION E_TESTE_CA11 ''Falha simulada pelo CA11 ao inserir o segundo item''');
  TAmbiente.Executar('CREATE TRIGGER TRG_TESTE_CA11 FOR PEDIDO_ITEM ACTIVE BEFORE INSERT POSITION 0 AS ' +
    'BEGIN IF (NEW.SEQUENCIA = 2) THEN EXCEPTION E_TESTE_CA11; END');
  try
    R := TAmbiente.Importar(9111);
  finally
    TAmbiente.Executar('DROP TRIGGER TRG_TESTE_CA11');
    TAmbiente.Executar('DROP EXCEPTION E_TESTE_CA11');
  end;

  Assert.AreEqual(stFalhaGravacao.Codigo, R.Status.Codigo, R.Mensagem);
  Assert.IsTrue(R.Mensagem.Contains('item 2'), 'Identifica a operação: ' + R.Mensagem);
  Assert.AreEqual(0, TAmbiente.Escalar('SELECT COUNT(*) FROM PEDIDO'), 'Sem cabeçalho');
  Assert.AreEqual(0, TAmbiente.Escalar('SELECT COUNT(*) FROM PEDIDO_ITEM'), 'Sem itens');
  Assert.AreEqual(0, TAmbiente.Escalar('SELECT SUM(QTD_RESERVADA) FROM ESTOQUE'), 'Sem reservas');
  Assert.AreEqual(1, TAmbiente.Escalar('SELECT COUNT(*) FROM IMPORTACAO_TENTATIVA WHERE ID = ' +
    R.TentativaId.ToString + ' AND STATUS = ''FALHA_GRAVACAO'''), 'Tentativa consultável como FALHA_GRAVACAO');
end;

procedure TTestesFalhas.TokensESenhaNaoAparecemNoHistorico;
var
  LSQL: string;
begin
  TAmbiente.Importar(9081); // passa por login, 401 e renovação
  TAmbiente.Importar(9082); // renovação recusada
  LSQL := 'SELECT COUNT(*) FROM IMPORTACAO_TENTATIVA ' +
    'WHERE MENSAGEM CONTAINING ''token-simulado'' OR MENSAGEM CONTAINING ''refresh-simulado''';
  // A senha do portal vem do .ini local (fora do repositório).
  if TConfig.Instancia.PortalSenha <> '' then
    LSQL := LSQL + ' OR MENSAGEM CONTAINING ' + QuotedStr(TConfig.Instancia.PortalSenha);
  Assert.AreEqual(0, TAmbiente.Escalar(LSQL), 'Nenhum token ou senha gravado no histórico');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesFalhas);

end.
