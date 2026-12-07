-- CA10b: vincula o código do portal 9999 a um produto do ERP e prepara seu estoque.
-- Depois, no histórico, selecione a rejeição do CA10a (pedido 9101) e use "Tentar novamente".
INSERT INTO PRODUTO (ID, COD_PORTAL, DESCRICAO) VALUES (3999, 9999, 'Produto de teste 9999');
INSERT INTO ESTOQUE (PRODUTO_ID, QTD_FISICA, QTD_RESERVADA) VALUES (3999, 10, 0);
COMMIT;
