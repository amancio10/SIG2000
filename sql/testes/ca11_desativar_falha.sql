-- Remove a falha artificial criada por ca11_ativar_falha.sql.
DROP TRIGGER TRG_TESTE_CA11;
DROP EXCEPTION E_TESTE_CA11;
COMMIT;
