unit Model.Utils;

{ Funções utilitárias sem dependência de banco ou interface. }

interface

uses
  System.SysUtils, System.JSON;

{ Arredonda para duas casas decimais (meio para cima), sem passar por ponto flutuante. }
function ArredondarMoeda(const AValor: Currency): Currency;

{ Lê um número JSON como Currency preservando o texto decimal original. }
function JsonParaMoeda(const AValor: TJSONValue): Currency;

function FormatarMoeda(const AValor: Currency): string;
function FormatarDataHora(const AValor: TDateTime): string;

{ Limita o texto ao tamanho de uma coluna VARCHAR. }
function LimitarTexto(const ATexto: string; const ATamanho: Integer): string;

{ Junta as linhas de um texto (ex.: mensagens de erro do Firebird) em uma só. }
function TextoEmUmaLinha(const ATexto: string): string;

implementation

uses
  System.Math;

function ArredondarMoeda(const AValor: Currency): Currency;
var
  LBruto, LCentavos, LResto: Int64;
begin
  // Currency é um Int64 escalado por 10.000.
  LBruto := PInt64(@AValor)^;
  LCentavos := LBruto div 100;
  LResto := LBruto mod 100;
  if LResto >= 50 then
    Inc(LCentavos)
  else if LResto <= -50 then
    Dec(LCentavos);
  PInt64(@Result)^ := LCentavos * 100;
end;

function JsonParaMoeda(const AValor: TJSONValue): Currency;
var
  LTexto: string;
begin
  if not (AValor is TJSONNumber) then
    raise EConvertError.Create('valor numérico esperado');
  LTexto := TJSONNumber(AValor).Value;
  if not TryStrToCurr(LTexto, Result, TFormatSettings.Invariant) then
    Result := TJSONNumber(AValor).AsDouble; // notação científica, por exemplo
end;

function FormatarMoeda(const AValor: Currency): string;
begin
  Result := FormatCurr('R$ #,##0.00', AValor);
end;

function FormatarDataHora(const AValor: TDateTime): string;
begin
  if AValor = 0 then
    Result := ''
  else
    Result := FormatDateTime('dd/mm/yyyy hh:nn:ss', AValor);
end;

function LimitarTexto(const ATexto: string; const ATamanho: Integer): string;
begin
  if Length(ATexto) <= ATamanho then
    Result := ATexto
  else
    Result := Copy(ATexto, 1, Max(0, ATamanho - 3)) + '...';
end;

function TextoEmUmaLinha(const ATexto: string): string;
begin
  Result := ATexto.Replace(#13#10, ' | ').Replace(#10, ' | ').Replace(#13, ' | ');
end;

end.
