unit Model.Servico.Importacao;

{ Rotina de importação de um pedido do portal (usada tanto por "Importar pedido"
  quanto por "Tentar novamente").

  Garantias:
  - Histórico: a tentativa é gravada e confirmada ANTES da venda e finalizada
    DEPOIS dela, em transações próprias. Um rollback da venda não apaga a
    tentativa nem as anteriores.
  - Saldo sob concorrência: na transação da venda, cada linha de ESTOQUE envolvida
    é lida com SELECT ... WITH LOCK, em ordem crescente de PRODUTO_ID (evita
    deadlock). Outra instância que tente reservar o mesmo produto espera o commit
    desta e então enxerga o saldo já reduzido. O UPDATE de reserva ainda exige
    saldo no WHERE, e o CHECK da tabela impede reserva maior que o físico.
  - Duplicidade: a existência do pedido é verificada no início e de novo depois
    dos bloqueios; a constraint UNIQUE de PEDIDO.COD_PORTAL é a barreira final
    (violação = JA_IMPORTADO).
  - Atomicidade: cabeçalho, itens e reservas são gravados na mesma transação. }

interface

uses
  System.SysUtils, System.Generics.Collections,
  FireDAC.Comp.Client,
  Model.Entidades, Model.Portal.Cliente,
  Model.DAO.Cliente, Model.DAO.Estoque, Model.DAO.Pedido, Model.DAO.Tentativa;

type
  TResultadoImportacao = record
    TentativaId: Integer;
    TentativaOrigemId: Integer;
    CodPedidoPortal: Integer;
    Status: TStatusTentativa;
    Mensagem: string;
    PedidoId: Integer;
    ClienteAusenteCodPortal: Integer; // > 0 quando a rejeição é por cliente
  end;

  TImportacaoServico = class
  private
    FConexao: TFDConnection;
    FPortal: TPortalServico;
    FClientes: TClienteDAO;
    FEstoque: TEstoqueDAO;
    FPedidos: TPedidoDAO;
    FTentativas: TTentativaDAO;
    procedure Processar(var AResultado: TResultadoImportacao);
    procedure ValidarCadastros(const APedido: TPortalPedido; var AResultado: TResultadoImportacao;
      out ACliente: TCliente; out AProdutos: TArray<TProdutoEstoque>);
    procedure GravarVenda(const APedido: TPortalPedido; const ACliente: TCliente;
      const AProdutos: TArray<TProdutoEstoque>; var AResultado: TResultadoImportacao);
  public
    constructor Create(AConexao: TFDConnection; APortal: TPortalServico);
    destructor Destroy; override;
    function Importar(const ACodPedidoPortal: Integer;
      const ATentativaOrigemId: Integer = 0): TResultadoImportacao;
  end;

  { Extrai o código externo do cliente ausente de uma mensagem de REJEITADO_CADASTRO. }
  function ClienteAusenteDaMensagem(const AMensagem: string): Integer;

implementation

uses
  System.Math, System.RegularExpressions, System.Generics.Defaults,
  Model.Conexao, Model.Config, Model.Utils;

const
  MAX_REPETICOES_BLOQUEIO = 3;
  // Padrão fixo usado na mensagem e lido de volta por ClienteAusenteDaMensagem.
  FMT_CLIENTE_AUSENTE = 'Cliente do portal %d sem cadastro';
  REGEX_CLIENTE_AUSENTE = 'Cliente do portal (\d+) sem cadastro';

type
  EFalhaGravacao = class(Exception);

function ClienteAusenteDaMensagem(const AMensagem: string): Integer;
var
  LMatch: TMatch;
begin
  LMatch := TRegEx.Match(AMensagem, REGEX_CLIENTE_AUSENTE);
  if LMatch.Success then
    Result := StrToIntDef(LMatch.Groups[1].Value, 0)
  else
    Result := 0;
end;

{ TImportacaoServico }

constructor TImportacaoServico.Create(AConexao: TFDConnection; APortal: TPortalServico);
begin
  inherited Create;
  FConexao := AConexao;
  FPortal := APortal;
  FClientes := TClienteDAO.Create(AConexao);
  FEstoque := TEstoqueDAO.Create(AConexao);
  FPedidos := TPedidoDAO.Create(AConexao);
  FTentativas := TTentativaDAO.Create(AConexao);
end;

destructor TImportacaoServico.Destroy;
begin
  FTentativas.Free;
  FPedidos.Free;
  FEstoque.Free;
  FClientes.Free;
  inherited;
end;

function TImportacaoServico.Importar(const ACodPedidoPortal,
  ATentativaOrigemId: Integer): TResultadoImportacao;
begin
  if ACodPedidoPortal <= 0 then
    raise EArgumentException.Create('Informe um número de pedido inteiro positivo.');

  Result := Default(TResultadoImportacao);
  Result.CodPedidoPortal := ACodPedidoPortal;
  Result.TentativaOrigemId := ATentativaOrigemId;
  Result.Status := stEmAndamento;

  // 1. Registra a tentativa (confirmada imediatamente).
  Result.TentativaId := FTentativas.Iniciar(ACodPedidoPortal, ATentativaOrigemId);

  try
    Processar(Result);
  except
    on E: Exception do
    begin
      if FConexao.InTransaction then
        FConexao.Rollback;
      Result.Status := stFalhaGravacao;
      Result.Mensagem := Format('Pedido %d: erro inesperado. %s', [ACodPedidoPortal, E.Message]);
    end;
  end;

  if ATentativaOrigemId > 0 then
    Result.Mensagem := Result.Mensagem +
      Format(' (Reprocessamento da tentativa %d.)', [ATentativaOrigemId]);

  Result.Mensagem := TextoEmUmaLinha(Result.Mensagem);

  // Finaliza a tentativa (transação própria, mesmo após rollback da venda).
  FTentativas.Finalizar(Result.TentativaId, Result.Status, Result.Mensagem);
end;

procedure TImportacaoServico.Processar(var AResultado: TResultadoImportacao);
var
  LExistente: TPedido;
  LRetorno: TRetornoPortal;
  LCliente: TCliente;
  LProdutos: TArray<TProdutoEstoque>;
  LCod: Integer;
  LSufixo: string;
begin
  LCod := AResultado.CodPedidoPortal;

  // 1. Já importado?
  if FPedidos.BuscarPorCodPortal(LCod, LExistente) then
  begin
    AResultado.Status := stJaImportado;
    AResultado.PedidoId := LExistente.Id;
    AResultado.Mensagem := Format('Pedido %d já foi importado (venda interna nº %d, cliente %d). ' +
      'Pedido e reservas existentes foram preservados.', [LCod, LExistente.Id, LExistente.ClienteId]);
    Exit;
  end;

  // 2. Consulta no portal.
  LRetorno := FPortal.ConsultarPedido(LCod);
  if LRetorno.Simulado then
    LSufixo := ' [resposta simulada]'
  else
    LSufixo := '';

  case LRetorno.Resultado of
    rpNaoEncontrado:
      begin
        AResultado.Status := stNaoEncontrado;
        AResultado.Mensagem := Format('Pedido %d não encontrado no portal. %s%s',
          [LCod, LRetorno.Detalhe, LSufixo]);
        Exit;
      end;
    rpFalhaAutenticacao:
      begin
        AResultado.Status := stFalhaAutenticacao;
        AResultado.Mensagem := Format('Pedido %d: falha de autenticação no portal. %s%s',
          [LCod, LRetorno.Detalhe, LSufixo]);
        Exit;
      end;
    rpFalhaApi:
      begin
        AResultado.Status := stFalhaApi;
        AResultado.Mensagem := Format('Pedido %d: falha na API do portal. %s%s',
          [LCod, LRetorno.Detalhe, LSufixo]);
        Exit;
      end;
  end;

  // 3. Cliente e produtos cadastrados no ERP?
  ValidarCadastros(LRetorno.Pedido, AResultado, LCliente, LProdutos);
  if AResultado.Status <> stEmAndamento then
  begin
    AResultado.Mensagem := AResultado.Mensagem + LSufixo;
    Exit;
  end;

  // 4. Saldo + gravação atômica.
  GravarVenda(LRetorno.Pedido, LCliente, LProdutos, AResultado);
  AResultado.Mensagem := AResultado.Mensagem + LSufixo;
end;

procedure TImportacaoServico.ValidarCadastros(const APedido: TPortalPedido;
  var AResultado: TResultadoImportacao; out ACliente: TCliente;
  out AProdutos: TArray<TProdutoEstoque>);
var
  LProblemas: TList<string>;
  LProdAusentes: TList<Integer>;
  I: Integer;
  LCodigos: string;
begin
  SetLength(AProdutos, Length(APedido.Itens));
  LProblemas := TList<string>.Create;
  LProdAusentes := TList<Integer>.Create;
  try
    if not FClientes.BuscarPorCodPortal(APedido.ClienteCodPortal, ACliente) then
    begin
      AResultado.ClienteAusenteCodPortal := APedido.ClienteCodPortal;
      LProblemas.Add(Format(FMT_CLIENTE_AUSENTE, [APedido.ClienteCodPortal]) +
        ' (use "Cadastrar cliente")');
    end;

    for I := 0 to High(APedido.Itens) do
      if not FEstoque.BuscarProdutoPorCodPortal(APedido.Itens[I].ProdutoCodPortal, AProdutos[I]) then
        if not LProdAusentes.Contains(APedido.Itens[I].ProdutoCodPortal) then
          LProdAusentes.Add(APedido.Itens[I].ProdutoCodPortal);

    if LProdAusentes.Count > 0 then
    begin
      LCodigos := '';
      for I := 0 to LProdAusentes.Count - 1 do
      begin
        if I > 0 then
          LCodigos := LCodigos + ', ';
        LCodigos := LCodigos + LProdAusentes[I].ToString;
      end;
      if LProdAusentes.Count = 1 then
        LProblemas.Add(Format('Produto do portal %s sem cadastro', [LCodigos]))
      else
        LProblemas.Add(Format('Produtos do portal %s sem cadastro', [LCodigos]));
    end;

    if LProblemas.Count > 0 then
    begin
      AResultado.Status := stRejeitadoCadastro;
      AResultado.Mensagem := Format('Pedido %d rejeitado. %s.', [APedido.CodPortal,
        string.Join('. ', LProblemas.ToArray)]);
      if LProdAusentes.Count > 0 then
        AResultado.Mensagem := AResultado.Mensagem +
          ' Após vincular o código a um produto no ERP e preparar seu estoque, use "Tentar novamente".'
      else
        AResultado.Mensagem := AResultado.Mensagem +
          ' Após cadastrar o cliente, use "Tentar novamente".';
      AResultado.Mensagem := AResultado.Mensagem + ' Nada foi gravado.';
    end;
  finally
    LProdAusentes.Free;
    LProblemas.Free;
  end;
end;

procedure TImportacaoServico.GravarVenda(const APedido: TPortalPedido;
  const ACliente: TCliente; const AProdutos: TArray<TProdutoEstoque>;
  var AResultado: TResultadoImportacao);
var
  LQuantidades: TDictionary<Integer, Integer>;
  LInfo: TDictionary<Integer, TProdutoEstoque>;
  LIds: TArray<Integer>;
  LFaltas: TList<string>;
  LTotal: Currency;
  LItem: TPedidoItem;
  LExistente: TPedido;
  LEtapa: string;
  LFisica, LReservada, LQtd, LRepeticao, I, LId: Integer;
  LAtraso: Integer;
begin
  // Soma as quantidades por produto (o mesmo produto pode vir em várias linhas).
  LQuantidades := TDictionary<Integer, Integer>.Create;
  LInfo := TDictionary<Integer, TProdutoEstoque>.Create;
  LFaltas := TList<string>.Create;
  try
    LTotal := 0;
    for I := 0 to High(APedido.Itens) do
    begin
      LId := AProdutos[I].Id;
      LInfo.AddOrSetValue(LId, AProdutos[I]);
      if LQuantidades.TryGetValue(LId, LQtd) then
        LQuantidades[LId] := LQtd + APedido.Itens[I].Quantidade
      else
        LQuantidades.Add(LId, APedido.Itens[I].Quantidade);
      LTotal := LTotal + APedido.Itens[I].TotalLiquido;
    end;
    LIds := LQuantidades.Keys.ToArray;
    TArray.Sort<Integer>(LIds); // ordem fixa de bloqueio: evita deadlock

    LRepeticao := 0;
    while True do
    begin
      Inc(LRepeticao);
      LFaltas.Clear;
      LEtapa := 'início da transação da venda';
      FConexao.StartTransaction;
      try
        // Bloqueia e valida o saldo de TODOS os produtos antes de gravar.
        for LId in LIds do
        begin
          LEtapa := Format('bloqueio do estoque do produto %d', [LId]);
          FEstoque.LerSaldoComBloqueio(LId, LFisica, LReservada);
          LQtd := LQuantidades[LId];
          if LFisica - LReservada < LQtd then
            LFaltas.Add(Format('Produto %d (portal %d - %s): solicitado %d, disponível %d',
              [LId, LInfo[LId].CodPortal, LInfo[LId].Descricao, LQtd, LFisica - LReservada]));
        end;

        if LFaltas.Count > 0 then
        begin
          FConexao.Rollback;
          AResultado.Status := stEstoqueInsuficiente;
          AResultado.Mensagem := Format('Pedido %d sem saldo suficiente. %s. ' +
            'Nenhum pedido, item ou reserva foi gravado.',
            [APedido.CodPortal, string.Join('; ', LFaltas.ToArray)]);
          Exit;
        end;

        // Revalida duplicidade já com os bloqueios em mãos.
        LEtapa := 'verificação de pedido já importado';
        if FPedidos.BuscarPorCodPortal(APedido.CodPortal, LExistente) then
        begin
          FConexao.Rollback;
          AResultado.Status := stJaImportado;
          AResultado.PedidoId := LExistente.Id;
          AResultado.Mensagem := Format('Pedido %d já foi importado (venda interna nº %d). ' +
            'Pedido e reservas existentes foram preservados.', [APedido.CodPortal, LExistente.Id]);
          Exit;
        end;

        LEtapa := 'inserção do cabeçalho do pedido';
        AResultado.PedidoId := FPedidos.InserirCabecalho(APedido.CodPortal, ACliente.Id, LTotal);

        for I := 0 to High(APedido.Itens) do
        begin
          LItem := Default(TPedidoItem);
          LItem.Sequencia := I + 1;
          LItem.ProdutoId := AProdutos[I].Id;
          LItem.Quantidade := APedido.Itens[I].Quantidade;
          LItem.PrecoUnitario := APedido.Itens[I].PrecoUnitario;
          LItem.TotalLiquido := APedido.Itens[I].TotalLiquido;
          LEtapa := Format('inserção do item %d (produto %d)', [LItem.Sequencia, LItem.ProdutoId]);
          FPedidos.InserirItem(AResultado.PedidoId, LItem);
        end;

        for LId in LIds do
        begin
          LEtapa := Format('reserva de %d unidade(s) do produto %d', [LQuantidades[LId], LId]);
          FEstoque.Reservar(LId, LQuantidades[LId]);
        end;

        LAtraso := TConfig.Instancia.AtrasoAntesCommitMs;
        if LAtraso > 0 then
          Sleep(LAtraso); // apenas para demonstrar concorrência (CA12/CA13)

        LEtapa := 'confirmação (commit) da transação';
        FConexao.Commit;

        AResultado.Status := stImportado;
        AResultado.Mensagem := Format('Pedido %d importado como venda interna nº %d ' +
          '(cliente %d - %s): %d item(ns), total líquido %s. Reservas confirmadas.',
          [APedido.CodPortal, AResultado.PedidoId, ACliente.Id, ACliente.Nome,
           Length(APedido.Itens), FormatarMoeda(LTotal)]);
        Exit;
      except
        on E: Exception do
        begin
          if FConexao.InTransaction then
            FConexao.Rollback;
          AResultado.PedidoId := 0;

          if EhConflitoDeBloqueio(E) and (LRepeticao < MAX_REPETICOES_BLOQUEIO) then
            Continue; // outra transação venceu a disputa: repete com dados novos

          if EhViolacaoDeUnicidade(E) and
             FPedidos.BuscarPorCodPortal(APedido.CodPortal, LExistente) then
          begin
            AResultado.Status := stJaImportado;
            AResultado.PedidoId := LExistente.Id;
            AResultado.Mensagem := Format('Pedido %d já foi importado por outra sessão ' +
              '(venda interna nº %d). Pedido e reservas existentes foram preservados.',
              [APedido.CodPortal, LExistente.Id]);
            Exit;
          end;

          AResultado.Status := stFalhaGravacao;
          AResultado.Mensagem := Format('Pedido %d: falha de gravação na etapa "%s". ' +
            'A transação foi desfeita (nenhum cabeçalho, item ou reserva gravado). Erro: %s',
            [APedido.CodPortal, LEtapa, E.Message]);
          Exit;
        end;
      end;
    end;
  finally
    LFaltas.Free;
    LInfo.Free;
    LQuantidades.Free;
  end;
end;

end.
