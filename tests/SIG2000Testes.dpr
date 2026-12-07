program SIG2000Testes;

{ Testes automatizados (DUnitX, console).

  Opções de linha de comando do DUnitX, por exemplo:
    --exit:Pause                 espera Enter no fim (padrão ao rodar pela IDE)
    --xmlfile:resultado.xml      relatório no formato NUnit
    --run:Testes.Concorrencia    roda só uma unit ou fixture
  Código de saída 0 = todos os testes passaram. }

{$IFNDEF TESTINSIGHT}
{$APPTYPE CONSOLE}
{$ENDIF}
{$STRONGLINKTYPES ON}

uses
  Winapi.Windows,
  System.SysUtils,
  DUnitX.TestFramework,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  Model.Entidades in '..\src\Model\Model.Entidades.pas',
  Model.Utils in '..\src\Model\Model.Utils.pas',
  Model.Config in '..\src\Model\Model.Config.pas',
  Model.Conexao in '..\src\Model\Model.Conexao.pas' {dmConexao: TDataModule},
  Model.DAO.Cliente in '..\src\Model\DAO\Model.DAO.Cliente.pas',
  Model.DAO.Estoque in '..\src\Model\DAO\Model.DAO.Estoque.pas',
  Model.DAO.Pedido in '..\src\Model\DAO\Model.DAO.Pedido.pas',
  Model.DAO.Tentativa in '..\src\Model\DAO\Model.DAO.Tentativa.pas',
  Model.Portal.Transporte in '..\src\Model\Portal\Model.Portal.Transporte.pas',
  Model.Portal.Cliente in '..\src\Model\Portal\Model.Portal.Cliente.pas',
  Model.Servico.Importacao in '..\src\Model\Servico\Model.Servico.Importacao.pas',
  Model.Servico.Estoque in '..\src\Model\Servico\Model.Servico.Estoque.pas',
  Model.Servico.Cliente in '..\src\Model\Servico\Model.Servico.Cliente.pas',
  Testes.Ambiente in 'Testes.Ambiente.pas',
  Testes.Unitarios in 'Testes.Unitarios.pas',
  Testes.Aceite in 'Testes.Aceite.pas',
  Testes.Falhas in 'Testes.Falhas.pas',
  Testes.Concorrencia in 'Testes.Concorrencia.pas';

var
  LRunner: ITestRunner;
  LResultados: IRunResults;
begin
  SetConsoleOutputCP(CP_UTF8);
  try
    TDUnitX.CheckCommandLine;
    LRunner := TDUnitX.CreateRunner;
    LRunner.UseRTTI := True;
    LRunner.FailsOnNoAsserts := False;
    if TDUnitX.Options.ConsoleMode <> TDunitXConsoleMode.Off then
      LRunner.AddLogger(TDUnitXConsoleLogger.Create(TDUnitX.Options.ConsoleMode = TDunitXConsoleMode.Quiet));
    if TDUnitX.Options.XMLOutputFile <> '' then
      LRunner.AddLogger(TDUnitXXMLNUnitFileLogger.Create(TDUnitX.Options.XMLOutputFile));

    LResultados := LRunner.Execute;
    if not LResultados.AllPassed then
      System.ExitCode := EXIT_ERRORS;

    if TDUnitX.Options.ExitBehavior = TDUnitXExitBehavior.Pause then
    begin
      System.Write('Fim. Pressione Enter para sair.');
      System.Readln;
    end;
  except
    on E: Exception do
    begin
      System.Writeln(E.ClassName, ': ', E.Message);
      System.ExitCode := EXIT_ERRORS;
    end;
  end;
  TAmbiente.Encerrar;
end.
