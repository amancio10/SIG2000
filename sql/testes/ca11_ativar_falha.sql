-- CA11: provoca uma falha REAL do banco ao inserir o segundo item de qualquer pedido.
-- Importe em seguida o pedido 9111 (dois itens). Resultado esperado: FALHA_GRAVACAO,
-- sem cabeçalho, itens ou reservas. Desfaça com ca11_desativar_falha.sql.
CREATE EXCEPTION E_TESTE_CA11 'Falha simulada pelo CA11 ao inserir o segundo item';
COMMIT;
SET TERM ^ ;
CREATE TRIGGER TRG_TESTE_CA11 FOR PEDIDO_ITEM ACTIVE BEFORE INSERT POSITION 0
AS
BEGIN
  IF (NEW.SEQUENCIA = 2) THEN
    EXCEPTION E_TESTE_CA11;
END^
SET TERM ; ^
COMMIT;
