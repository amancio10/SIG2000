# SIG-2000 - Importação de pedidos B2B com reserva de estoque.

Aplicação desktop em **Delphi 12 (VCL)** com banco **Firebird**. Ela importa pedidos do portal B2B (DummyJSON), valida cadastro e estoque, reserva o saldo de forma atômica e mantém o histórico de tentativas com reprocessamento. A especificação completa está em [Desafio técnico SIG-2000](https://github.com/araujor82/SIG-2000).

## Versões e dependências

| Item | Versão |
|---|---|
| Delphi | 12 Athens (BDS 23.0, compilador 36.0), Win32 |
| Firebird | 2.5.9 (Super Server), dialeto 3 |
| Cliente Firebird | `fbclient.dll` 32 bits, em `bin` |
| Testes | DUnitX (fontes em `tests\lib\DUnitX`) |

Só há **componentes nativos**: VCL, FireDAC (`FireDAC.Phys.FB`), `System.Net.HttpClient`, `System.JSON` e DUnitX. Nenhum pacote de terceiros.

## Estrutura (MVC)

```
SIG2000Grupo.groupproj    Grupo de projetos: aplicação + testes
bin/                      Executável e dependências
  SIG2000.exe             Gerado ao compilar (fora do Git)
  SIG2000.ini.exemplo     Modelo da configuração, sem senhas
  SIG2000.ini             Configuração local com as senhas (fora do Git)
  fbclient.dll            Cliente Firebird 32 bits
  simulacao/              Respostas HTTP simuladas (pedido_<numero>.json)
banco/SIG2000.FDB         Banco com estrutura e carga inicial
sql/                      01_estrutura.sql, 02_carga_inicial.sql e sql/testes/*
src/SIG2000.dproj         Aplicação VCL
  Model/
    Model.Conexao         DataModule de conexão (TFDConnection, driver FB, cursor de espera)
    Model.Entidades       DTOs e status das tentativas
    Model.Config          Leitura do SIG2000.ini
    DAO/                  Cliente, Estoque (+ movimentos), Pedido, Tentativa
    Portal/               Transporte HTTP (real ou simulado) e cliente da API
    Servico/              Regras: Importação, Estoque, Cliente
  Controller/             Importacao, Cliente, Estoque, Configuracao
  View/                   Principal (consultas em TFDQuery), ClienteCadastro, AjusteEstoque, Configuracao
tests/SIG2000Testes.dproj Testes DUnitX (console)
  bin/SIG2000Testes.ini.exemplo  Modelo da configuração dos testes, sem senhas
  simulacao/pedido_1.json Pedido 1 da DummyJSON, para os testes rodarem sem internet
  lib/DUnitX/             Fontes do DUnitX (Apache 2.0)
```

- **Conexão:** fica no DataModule `dmConexao` (`src\Model\Model.Conexao.pas/.dfm`), que configura `fdConexao` a partir do `.ini`. As importações rodam em threads, e cada uma pede ao DataModule uma conexão própria, com a mesma configuração (`NovaConexao`).
- **Consultas das telas:** as grades da tela principal são `TFDQuery` + `TDataSource` + `TDBGrid` na própria tela, todos somente leitura e ligados a `dmConexao.fdConexao`. O SQL fica no código, nas constantes `SQL_*` de `View.Principal.pas` (não no `.dfm`); o `WHERE` dos filtros é montado conforme a pesquisa, para o Firebird usar os índices. As consultas são:
  - histórico de tentativas;
  - pedidos e seus itens (mestre-detalhe);
  - clientes;
  - produtos e movimentos.
- **Gravações:** importação, cadastro de cliente, entrada e saída passam pelos Controllers. Eles chamam os serviços do Model, que concentram as regras, as transações e os bloqueios. Os DAOs contêm apenas SQL.

## Como compilar

Abra `SIG2000Grupo.groupproj` no Delphi 12 e use **Build All**, ou compile cada projeto em Win32:

- `src\SIG2000.dproj` gera `bin\SIG2000.exe`;
- `tests\SIG2000Testes.dproj` gera `tests\bin\SIG2000Testes.exe`.

O `fbclient.dll` de 32 bits precisa estar em `bin`. Ele fica na pasta `bin` da instalação do Firebird 2.5, ou em `WOW64` no Firebird 64 bits.

**DUnitX:** os fontes oficiais do DUnitX (licença Apache 2.0) acompanham o repositório em `tests\lib\DUnitX\Source`, já incluída no caminho de busca do projeto de testes. Assim os testes compilam mesmo em instalações do Delphi sem o DUnitX para Win32, sem nenhuma configuração.

## Configuração

A configuração fica em `bin\SIG2000.ini`. Caminhos relativos partem da pasta do executável.

**Senhas configuradas localmente:** nenhuma senha está no repositório, nem no código nem em `.ini` versionado. O `SIG2000.ini` fica fora do Git (`.gitignore`); o repositório traz só o modelo `SIG2000.ini.exemplo`, com as senhas em branco.
- Na primeira execução, se o `.ini` não existir, ele é criado sem senhas e a aplicação abre a tela **Credenciais desta instalação**, que pede usuário e senha do banco Firebird e do portal. Elas são gravadas só no `.ini` desta máquina.
- Se a conexão com o banco falhar, a aplicação oferece a mesma tela para revisar as credenciais e tentar de novo.
- Para o portal DummyJSON, use a conta de demonstração do enunciado (usuário `emilys`) ou outra da lista pública de usuários.

| Seção | Chave | Padrão |
|---|---|---|
| Banco | Servidor / Porta | `localhost` / `3050` |
| Banco | Arquivo | `..\banco\SIG2000.FDB` |
| Banco | Usuario / Senha | `SYSDBA` / *(informada localmente)* |
| Banco | BibliotecaCliente | `fbclient.dll` |
| Banco | LockTimeoutSeg | `30` (espera máxima por um registro bloqueado) |
| Portal | UrlBase / Usuario / Senha | `https://dummyjson.com` / `emilys` / *(informada localmente)* |
| Simulacao | Ativa / Pasta | `1` / `simulacao` (aceita várias pastas separadas por `;`) |
| Testes | AtrasoAntesCommitMs | `0` (pausa antes do commit, para demonstrar concorrência) |

Os tokens `accessToken` e `refreshToken` ficam **só em memória**. Eles não são gravados em disco, no banco nem no histórico (há um teste automatizado que confere o histórico).

Para criar um banco novo com a estrutura e a carga inicial, use o `isql` do Firebird (com a senha do SYSDBA da sua instalação):

```
isql -user SYSDBA -password <senha>
SQL> CREATE DATABASE 'localhost:C:\caminho\banco\SIG2000.FDB' PAGE_SIZE 16384;
SQL> INPUT 'sql\01_estrutura.sql';
SQL> COMMIT;
SQL> INPUT 'sql\02_carga_inicial.sql';
SQL> EXIT;
```

## Uso

- **Importação e histórico:** informe o número do pedido e clique em **Importar pedido**. O histórico lista todas as tentativas, com o resultado colorido.
  - Ao selecionar uma tentativa encerrada com falha ou rejeição, **Tentar novamente** fica disponível.
  - Numa rejeição por cliente ausente, **Cadastrar cliente** abre o cadastro com o código do portal já preenchido.
  - **Ver pedido** abre a venda importada.
- **Pedidos:** mostra o cabeçalho (número externo, venda interna, cliente, total) e os itens do pedido selecionado (produto, quantidade, preço unitário, valor líquido). O total do pedido aparece ao lado da soma dos itens, para conferência.
- **Clientes:** consulta por nome, código interno ou código do portal, e **Novo cliente**.
- **Estoque:** consulta por código interno, código do portal ou descrição, com físico, reservado e disponível. **Entrada** e **Saída** exigem quantidade e motivo. Os movimentos listados são os do produto selecionado ou, com a opção marcada, os de todos.

### Respostas simuladas

Com `[Simulacao] Ativa=1`, os números que têm um arquivo `pedido_<numero>.json` em uma das pastas configuradas usam a resposta simulada. Os demais consultam a API real.

A rotina de importação e o cliente HTTP (login, 401, refresh e repetição única) são os mesmos nos dois casos. Só a camada de transporte (`IPortalTransporte`) muda. No cenário:
- `busca` é a sequência de status devolvida a cada GET (por exemplo `[401, 200]`);
- `login` e `refresh` são os status dessas rotas.

| Pedido | Cenário |
|---|---|
| 9081 | CA08: 401 na busca e renovação aceita |
| 9082 | CA08: 401 na busca e renovação recusada |
| 9091 / 9092 | CA09: 404 / 503 |
| 9101 | CA10a/b: cliente 2, produto 113 e produto **9999** (ausente) |
| 9103 | CA10c/f: cliente **9999** (ausente), 1 unidade do produto 113 |
| 9111 | CA11: dois itens (113 e 122) |
| 9121 / 9122 | CA12: 4 unidades do produto 86 (interno 2086) cada |
| 9131 | CA13: produto 104 em duas linhas (2 + 1) |
| 9141 | CA14: 4 unidades do produto 86 |

## Testes automatizados (DUnitX)

Antes da primeira execução, copie `tests\bin\SIG2000Testes.ini.exemplo` para `tests\bin\SIG2000Testes.ini` e informe a senha do banco em `[Banco] Senha` (o portal é simulado nos testes, então a senha do portal é opcional). Esse `.ini` fica fora do Git. Sem ele, os testes param com uma mensagem dizendo o que fazer.

Rode `tests\SIG2000Testes.dproj` pela IDE: em Debug, o console espera um Enter no fim. Também dá para executar `tests\bin\SIG2000Testes.exe` direto. Opções úteis:

- `--xmlfile:resultado.xml` gera o relatório no formato NUnit;
- `--run:Testes.Concorrencia` roda só uma unit ou fixture;
- `--exit:Pause` espera um Enter no fim.

O código de saída é 0 quando todos os testes passam.

**Exceções no depurador:** os testes de concorrência (CA12–CA14) e de falha provocam de propósito conflitos de bloqueio (`deadlock / update conflicts with concurrent update`) e erros da API. O sistema trata essas exceções: repete a transação ou registra a falha. Mesmo assim, rodando com F9 o depurador para em cada uma delas. Há três formas de evitar isso:
- clicar em **Continue** quando o depurador parar;
- rodar sem depurar (**Shift+Ctrl+F9**);
- em *Tools > Options > Debugger > Embarcadero Debuggers > Language Exceptions*, adicionar `EIBNativeException` e `EFDDBEngineException` à lista de exceções ignoradas, ou marcar "Ignore this exception type" na própria janela do aviso.

Como os testes rodam:
- **Banco:** usam um banco **exclusivo** (`tests\bin\SIG2000_TESTES.FDB`, definido em `tests\bin\SIG2000Testes.ini`). Ele é recriado a cada execução pelo FireDAC (`TFDScript`) com os mesmos scripts de `sql\`. Por segurança, os testes recusam rodar sobre um arquivo chamado `SIG2000.FDB`.
- **Dados:** antes de cada caso, os dados voltam à carga inicial. A exceção é a sequência CA01–CA07, que começa da carga inicial e segue encadeada.
- **Portal:** sempre simulado, então os testes não acessam a internet. O pedido 1 vem de `tests\simulacao\pedido_1.json`, que é a resposta real da DummyJSON. Os demais cenários vêm de `bin\simulacao`.

Resultado atual: **42 testes, 42 aprovados** (cerca de 10 s).

| Fixture | Casos |
|---|---|
| `TTestesAceite` | CA01 a CA07 em sequência, como no roteiro da interface |
| `TTestesFalhas` | CA08a, CA08b, CA09a (404), CA09b (503), CA10a a CA10f, CA11 (trigger que falha no item 2) e tokens/senha fora do histórico |
| `TTestesConcorrencia` | CA12, CA13 e CA14 com conexões independentes (duas instâncias), cada importação numa thread segurando a transação aberta antes do commit |
| `TTestesProtocoloPortal` | Login → 401 → renovação → uma única repetição, renovação recusada, login recusado, 404, 503, sem resposta, resposta inválida e pedido diferente do solicitado, com um transporte falso que registra as chamadas |
| `TTestesConversao`, `TTestesStatus` | Arredondamento e leitura de valores do JSON, limites de texto, status das tentativas e leitura do cliente ausente na mensagem |

## Reproduzindo os critérios de aceite pela interface

Comece com um banco recém-criado (veja **Configuração**). Os scripts de `sql\testes` podem ser executados no `isql` (`INPUT 'sql\testes\<arquivo>.sql';`) ou em qualquer ferramenta de SQL para Firebird.

1. **CA01:** importe `1`. Resultado: `ESTOQUE_INSUFICIENTE` (produto 501, solicitado 4, disponível 3).
2. **CA02:** na aba Estoque, selecione o 501, clique em **Entrada** e informe 2 e um motivo.
3. **CA03:** no histórico, selecione a tentativa do CA01 e clique em **Tentar novamente**. Resultado: `IMPORTADO`, com a coluna Origem apontando para a tentativa original. O 501 fica com 5 físico, 4 reservado e 1 disponível.
4. **CA04:** clique em **Ver pedido** e confira cliente, itens e total.
5. **CA05:** importe `1` de novo. Resultado: `JA_IMPORTADO`.
6. **CA06:** no 501, uma **Saída** de 2 é recusada, informando o solicitado e o disponível. Em seguida, registre uma saída de 1.
7. **CA07:** feche e reabra a aplicação. Pedido, saldos, dois movimentos e três tentativas continuam lá.
8. **CA08/CA09:** importe 9081, 9082, 9091 e 9092.
9. **CA10a/b:** importe 9101 (rejeição pelo produto 9999). Execute `sql\testes\ca10b_cadastrar_produto_9999.sql` e use **Tentar novamente** na rejeição.
10. **CA10c–f:** importe 9103 (rejeição pelo cliente 9999). Use **Cadastrar cliente** (o código 9999 vem preenchido) com o nome "Distribuidora de Teste". Na aba Clientes, tente outro nome com o código 9999: a duplicidade é recusada. Depois, use **Tentar novamente** na rejeição.
11. **CA11:** execute `sql\testes\ca11_ativar_falha.sql`, importe 9111 e veja `FALHA_GRAVACAO` sem nada gravado. Depois, execute `sql\testes\ca11_desativar_falha.sql`.
12. **CA12/CA13:** execute `sql\testes\ca12_ca14_preparar_produto_2086.sql` e defina `AtrasoAntesCommitMs=5000` no ini. Abra duas instâncias e, em até 5 s, importe 9121 numa e 9122 na outra (CA12), ou 9131 nas duas (CA13).
13. **CA14:** prepare o 2086 de novo com o mesmo script. Na instância A, abra **Saída** do 2086 (a tela mostra 5 disponíveis). Na instância B, importe 9141. Na A, confirme uma saída de 2: ela é recusada com "Disponível no momento: 1".

`sql\testes\conferencia.sql` traz consultas para conferir tentativas, pedidos, itens, saldos e movimentos.

## Integridade: concorrência, duplicidade e histórico

**Saldo sob concorrência.** Toda conexão usa `READ COMMITTED` + `WAIT` (com `lock_timeout`), configurados no DataModule.
- Na transação da venda, cada linha de `ESTOQUE` envolvida é lida com `SELECT ... WITH LOCK`, em ordem crescente de `PRODUTO_ID`. A ordem fixa evita deadlock.
- Uma segunda instância que tente reservar o mesmo produto espera o commit da primeira e então lê o saldo já reduzido. Por isso nunca reserva sobre um disponível desatualizado.
- Quantidades repetidas do mesmo produto são somadas antes da validação.
- O `UPDATE` da reserva ainda exige `QTD_FISICA - QTD_RESERVADA >= :qtd`, e o `CHECK` da tabela é a última barreira.
- Saídas de estoque usam o mesmo bloqueio, então a recusa considera o disponível no momento da gravação (CA14).
- Conflitos de bloqueio ou deadlock fazem a transação ser repetida, até 3 vezes.

**Duplicidade de pedidos.** O número externo é verificado no início da tentativa e de novo dentro da transação, depois dos bloqueios. A barreira final é a constraint `UNIQUE` de `PEDIDO.COD_PORTAL`. Se duas instâncias passarem juntas pelas verificações, a segunda recebe a violação de unicidade, faz rollback e registra `JA_IMPORTADO` (CA13).

**Histórico após rollback.**
- A tentativa é gravada como `EM_ANDAMENTO` e confirmada numa transação própria **antes** da venda. Depois que a venda é confirmada ou revertida, a tentativa é finalizada em **outra** transação.
- Cabeçalho, itens e reservas ficam na mesma transação: qualquer falha desfaz os três, e a tentativa continua consultável como `FALHA_GRAVACAO`, com a etapa que falhou (CA11).
- Reprocessar cria sempre uma nova tentativa, ligada à original por `TENTATIVA_ORIGEM_ID`. A original nunca é alterada.
