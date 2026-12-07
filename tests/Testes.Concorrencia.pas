unit Testes.Concorrencia;

{ CA12 a CA14 com conexões independentes, como duas instâncias da aplicação.
  Cada importação roda numa thread com a sua própria conexão e segura a
  transação aberta por AtrasoAntesCommitMs antes do commit, para que as duas
  operações se sobreponham. As threads só guardam o resultado; os Assert
  ficam na thread do teste, depois do WaitFor. }

interface

uses
  System.SysUtils, System.Classes,
  DUnitX.TestFramework,
  Model.Entidades, Model.Servico.Importacao;

type
  [TestFixture]
  TTestesConcorrencia = class
  private
    procedure ImportarAoMesmoTempo(const ACodA, ACodB: Integer;
      out AResultadoA, AResultadoB: TResultadoImportacao);
  public
    [SetupFixture]
    procedure Preparar;
    [Setup]
    procedure ReiniciarDados;
    [TearDown]
    procedure Finalizar;

    [Test]
    procedure CA12_DuasVendasDisputamOMesmoSaldo;
    [Test]
    procedure CA13_MesmoPedidoEmDuasInstancias;
    [Test]
    procedure CA14_SaidaDuranteReservaDeOutraInstancia;
  end;

implementation

uses
  Model.Config, Model.Servico.Estoque, Testes.Ambiente;

const
  PRODUTO_CA12_CA14 = 2086; // portal 86
  PRODUTO_CA13 = 2104;      // portal 104

{ TTestesConcorrencia }

procedure TTestesConcorrencia.Preparar;
begin
  TAmbiente.Preparar;
end;

procedure TTestesConcorrencia.ReiniciarDados;
begin
  TAmbiente.ReiniciarDados;
  TConfig.Instancia.AtrasoAntesCommitMs := 1500;
end;

procedure TTestesConcorrencia.Finalizar;
begin
  TConfig.Instancia.AtrasoAntesCommitMs := 0;
end;

procedure TTestesConcorrencia.ImportarAoMesmoTempo(const ACodA, ACodB: Integer;
  out AResultadoA, AResultadoB: TResultadoImportacao);
var
  LA, LB: TThread;
begin
  LA := TAmbiente.ThreadImportacao(ACodA, @AResultadoA);
  LB := TAmbiente.ThreadImportacao(ACodB, @AResultadoB);
  try
    LA.Start;
    LB.Start;
    LA.WaitFor;
    LB.WaitFor;
  finally
    LA.Free;
    LB.Free;
  end;
end;

procedure TTestesConcorrencia.CA12_DuasVendasDisputamOMesmoSaldo;
var
  RA, RB: TResultadoImportacao;
  LFisica, LReservada: Integer;
begin
  TAmbiente.DefinirDisponivel(PRODUTO_CA12_CA14, 5);
  ImportarAoMesmoTempo(9121, 9122, RA, RB);

  Assert.IsTrue(
    ((RA.Status = stImportado) and (RB.Status = stEstoqueInsuficiente)) or
    ((RB.Status = stImportado) and (RA.Status = stEstoqueInsuficiente)),
    Format('Uma confirmada e outra ESTOQUE_INSUFICIENTE. A: %s %s | B: %s %s',
      [RA.Status.Codigo, RA.Mensagem, RB.Status.Codigo, RB.Mensagem]));
  TAmbiente.Saldo(PRODUTO_CA12_CA14, LFisica, LReservada);
  Assert.AreEqual(4, LReservada, 'Quatro unidades reservadas');
  Assert.AreEqual(1, LFisica - LReservada, 'Uma disponível');
end;

procedure TTestesConcorrencia.CA13_MesmoPedidoEmDuasInstancias;
var
  RA, RB: TResultadoImportacao;
begin
  ImportarAoMesmoTempo(9131, 9131, RA, RB);

  Assert.IsTrue(
    ((RA.Status = stImportado) and (RB.Status = stJaImportado)) or
    ((RB.Status = stImportado) and (RA.Status = stJaImportado)),
    Format('Uma IMPORTADO e outra JA_IMPORTADO. A: %s %s | B: %s %s',
      [RA.Status.Codigo, RA.Mensagem, RB.Status.Codigo, RB.Mensagem]));
  Assert.AreEqual(1, TAmbiente.Escalar('SELECT COUNT(*) FROM PEDIDO WHERE COD_PORTAL = 9131'), 'Uma única venda');
  Assert.AreEqual(3, TAmbiente.Reservado(PRODUTO_CA13), 'Uma única reserva (2 + 1 unidades)');
end;

procedure TTestesConcorrencia.CA14_SaidaDuranteReservaDeOutraInstancia;
var
  RA: TResultadoImportacao;
  LAjuste: TResultadoAjuste;
  LThread: TThread;
  LFisicaAntes, LReservadaAntes, LFisica, LReservada: Integer;
begin
  TAmbiente.DefinirDisponivel(PRODUTO_CA12_CA14, 5);
  TAmbiente.Saldo(PRODUTO_CA12_CA14, LFisicaAntes, LReservadaAntes);
  Assert.AreEqual(5, LFisicaAntes - LReservadaAntes, 'A tela de saída abriria com 5 disponíveis');

  TConfig.Instancia.AtrasoAntesCommitMs := 2000;
  LThread := TAmbiente.ThreadImportacao(9141, @RA);
  try
    LThread.Start;
    Sleep(700); // B já bloqueou e reservou, mas ainda não confirmou
    LAjuste := TAmbiente.Movimentar(PRODUTO_CA12_CA14, tmSaida, 2, 'Saída concorrente');
    LThread.WaitFor;
  finally
    LThread.Free;
  end;

  Assert.AreEqual(stImportado.Codigo, RA.Status.Codigo, 'Outra instância reservou 4: ' + RA.Mensagem);
  Assert.IsFalse(LAjuste.Sucesso, 'Saída recusada');
  Assert.IsTrue(LAjuste.Mensagem.Contains('Disponível no momento: 1'),
    'Considera o disponível atual: ' + LAjuste.Mensagem);
  TAmbiente.Saldo(PRODUTO_CA12_CA14, LFisica, LReservada);
  Assert.AreEqual(LReservadaAntes + 4, LReservada, 'Reserva preservada');
  Assert.AreEqual(LFisicaAntes, LFisica, 'Físico inalterado');
  Assert.AreEqual(0, TAmbiente.Escalar('SELECT COUNT(*) FROM MOVIMENTO_ESTOQUE'), 'Nenhuma saída gravada');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesConcorrencia);

end.
