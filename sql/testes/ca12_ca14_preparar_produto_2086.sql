-- CA12 e CA14: deixa exatamente cinco unidades disponíveis do produto 2086 (portal 86).
UPDATE ESTOQUE SET QTD_FISICA = QTD_RESERVADA + 5 WHERE PRODUTO_ID = 2086;
COMMIT;
