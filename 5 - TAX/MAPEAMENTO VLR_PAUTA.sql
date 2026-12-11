CREATE OR REPLACE PROCEDURE STP_AD_GERA_TABELA_ST (
    P_DT_INICIAL IN DATE DEFAULT DATE '2025-01-01'
)
AS
    V_MAX_CODTAB       NUMBER;
    V_MAX_NUTAB        NUMBER;

    V_QTD_BASE         NUMBER := 0;
    V_QTD_NTA          NUMBER := 0;
    V_QTD_TAB          NUMBER := 0;
    V_QTD_EXC          NUMBER := 0;
    V_QTD_ICM          NUMBER := 0;

    V_QTD_TEMP         NUMBER := 0;

    V_ETAPA            VARCHAR2(100);

BEGIN

    DBMS_OUTPUT.PUT_LINE('==============================================');
    DBMS_OUTPUT.PUT_LINE('INICIO STP_AD_GERA_TABELA_ST');
    DBMS_OUTPUT.PUT_LINE(
        'Data inicial: ' || TO_CHAR(P_DT_INICIAL, 'DD/MM/YYYY')
    );
    DBMS_OUTPUT.PUT_LINE('==============================================');


    ------------------------------------------------------------------
    -- ETAPA 1
    -- VERIFICA / CRIA TABELA TEMPORARIA
    ------------------------------------------------------------------
    V_ETAPA := '1 - VERIFICAR TABELA TEMPORARIA';

    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE(
        'ETAPA 1 - Verificando AD_TTKPAUTA_ST...'
    );


    SELECT COUNT(*)
      INTO V_QTD_TEMP
      FROM USER_TABLES
     WHERE TABLE_NAME = 'AD_TTKPAUTA_ST';


    IF V_QTD_TEMP = 0 THEN

        DBMS_OUTPUT.PUT_LINE(
            'AD_TTKPAUTA_ST nao existe. Criando GLOBAL TEMPORARY TABLE...'
        );

        EXECUTE IMMEDIATE '
            CREATE GLOBAL TEMPORARY TABLE AD_TTKPAUTA_ST (
                NUNOTA         NUMBER,
                CODEMP         NUMBER,
                DTNEG          DATE,
                CODPROD        NUMBER,
                NCM            VARCHAR2(20),
                UFORIG         VARCHAR2(2),
                UFDEST         VARCHAR2(2),
                MODBCICMSST    NUMBER,
                VLR_PAUTA_ST   NUMBER
            )
            ON COMMIT PRESERVE ROWS
        ';

        DBMS_OUTPUT.PUT_LINE(
            'AD_TTKPAUTA_ST criada com sucesso.'
        );

    ELSE

        DBMS_OUTPUT.PUT_LINE(
            'AD_TTKPAUTA_ST ja existe.'
        );

    END IF;


    ------------------------------------------------------------------
    -- ETAPA 2
    -- LIMPA DADOS TEMPORARIOS DA SESSAO
    ------------------------------------------------------------------
    V_ETAPA := '2 - LIMPAR AD_TTKPAUTA_ST';

    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE(
        'ETAPA 2 - Limpando dados temporarios...'
    );

    DELETE FROM AD_TTKPAUTA_ST;

    DBMS_OUTPUT.PUT_LINE(
        'Registros removidos: ' || SQL%ROWCOUNT
    );


    ------------------------------------------------------------------
    -- ETAPA 3
    -- MONTA BASE DA PAUTA ST
    ------------------------------------------------------------------
    V_ETAPA := '3 - GERAR BASE AD_TTKPAUTA_ST';

    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE(
        'ETAPA 3 - Gerando base da pauta ST...'
    );


    INSERT INTO AD_TTKPAUTA_ST (
        NUNOTA,
        CODEMP,
        DTNEG,
        CODPROD,
        NCM,
        UFORIG,
        UFDEST,
        MODBCICMSST,
        VLR_PAUTA_ST
    )

    WITH ITENS AS (
        SELECT
            CAB.NUNOTA,
            CAB.CODEMP,
            CAB.DTNEG,

            ITE.SEQUENCIA,
            ITE.CODPROD,

            PRO.NCM,

            PITI.UFORIG,
            PITI.UFDEST_REGRA AS UFDEST,
            PITI.MODBCICMSST,

            DIN.BASE,
            ITE.QTDNEG,

            ROW_NUMBER() OVER (
                PARTITION BY
                    ITE.CODPROD,
                    UFS.UF
                ORDER BY
                    CAB.DTNEG DESC,
                    CAB.NUNOTA DESC,
                    ITE.SEQUENCIA DESC
            ) AS RN

        FROM TGFCAB CAB

        INNER JOIN TGFITE ITE
            ON ITE.NUNOTA = CAB.NUNOTA

        INNER JOIN TGFDIN DIN
            ON DIN.NUNOTA = ITE.NUNOTA
           AND DIN.SEQUENCIA = ITE.SEQUENCIA
           AND DIN.CODIMP = 2

        INNER JOIN TGFPAR PAR
            ON PAR.CODPARC = CAB.CODPARC

        INNER JOIN TSICID CID
            ON CID.CODCID = PAR.CODCID

        INNER JOIN TSIUFS UFS
            ON UFS.CODUF = CID.UF

        INNER JOIN TGFPRO PRO
            ON PRO.CODPROD = ITE.CODPROD

        INNER JOIN AD_TTKPITI PITI
            ON PITI.NCM = PRO.NCM
           AND PITI.UFDEST_REGRA = UFS.UF
           AND PITI.MODBCICMSST <> 4
           AND PITI.CSTCSOSN = 10

        WHERE DIN.BASE > 0
          AND ITE.QTDNEG > 0
          AND CAB.TIPMOV = 'V'
          AND CAB.DTNEG > P_DT_INICIAL
    )

    SELECT
        NUNOTA,
        CODEMP,
        DTNEG,
        CODPROD,
        NCM,
        UFORIG,
        UFDEST,
        MODBCICMSST,
        BASE / NULLIF(QTDNEG, 0)

    FROM ITENS

    WHERE RN = 1;


    V_QTD_BASE := SQL%ROWCOUNT;


    DBMS_OUTPUT.PUT_LINE(
        'Registros inseridos na AD_TTKPAUTA_ST: ' ||
        V_QTD_BASE
    );


    ------------------------------------------------------------------
    -- VALIDA SE ENCONTROU PAUTA
    ------------------------------------------------------------------
    IF V_QTD_BASE = 0 THEN

        DBMS_OUTPUT.PUT_LINE('');
        DBMS_OUTPUT.PUT_LINE(
            'Nenhum registro de pauta encontrado.'
        );

        DBMS_OUTPUT.PUT_LINE(
            'Procedure encerrada sem alteracoes.'
        );

        RETURN;

    END IF;


    ------------------------------------------------------------------
    -- ETAPA 4
    -- BUSCA MAIOR CODTAB
    ------------------------------------------------------------------
    V_ETAPA := '4 - BUSCA MAX CODTAB';

    SELECT NVL(MAX(CODTAB), 0)
      INTO V_MAX_CODTAB
      FROM TGFNTA;


    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE(
        'Maior CODTAB atual: ' || V_MAX_CODTAB
    );


    ------------------------------------------------------------------
    -- ETAPA 5
    -- CRIA TGFNTA
    ------------------------------------------------------------------
    V_ETAPA := '5 - INSERT TGFNTA';

    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE(
        'ETAPA 5 - Criando TGFNTA...'
    );


    FOR R IN (

        SELECT
            X.UFDEST,
            X.MODBCICMSST,
            X.NOMETAB

        FROM (
            SELECT DISTINCT
                P.UFDEST,
                P.MODBCICMSST,

                CASE P.MODBCICMSST
                    WHEN 0 THEN
                        'ST - PRECO TABELADO/' || P.UFDEST

                    WHEN 1 THEN
                        'ST - LISTA NEGATIVA/' || P.UFDEST

                    WHEN 2 THEN
                        'ST - LISTA POSITIVA/' || P.UFDEST

                    WHEN 3 THEN
                        'ST - LISTA NEUTRA/' || P.UFDEST

                    WHEN 5 THEN
                        'ST - PAUTA/' || P.UFDEST
                END AS NOMETAB

            FROM AD_TTKPAUTA_ST P

            WHERE P.MODBCICMSST IN (0,1,2,3,5)

        ) X

        WHERE NOT EXISTS (
            SELECT 1
            FROM TGFNTA NTA
            WHERE NTA.NOMETAB = X.NOMETAB
        )

        ORDER BY
            X.UFDEST,
            X.MODBCICMSST
    )

    LOOP

        V_MAX_CODTAB := V_MAX_CODTAB + 1;


        INSERT INTO TGFNTA (
            ATIVO,
            CODTAB,
            NOMETAB
        )
        VALUES (
            'S',
            V_MAX_CODTAB,
            R.NOMETAB
        );


        V_QTD_NTA := V_QTD_NTA + 1;


        DBMS_OUTPUT.PUT_LINE(
            'TGFNTA criada -> CODTAB: ' ||
            V_MAX_CODTAB ||
            ' | ' ||
            R.NOMETAB
        );

    END LOOP;


    DBMS_OUTPUT.PUT_LINE(
        'Total de TGFNTA criadas: ' ||
        V_QTD_NTA
    );


    ------------------------------------------------------------------
    -- ETAPA 6
    -- BUSCA MAIOR NUTAB
    ------------------------------------------------------------------
    V_ETAPA := '6 - BUSCA MAX NUTAB';


    SELECT NVL(MAX(NUTAB), 0)
      INTO V_MAX_NUTAB
      FROM TGFTAB;


    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE(
        'Maior NUTAB atual: ' ||
        V_MAX_NUTAB
    );


    ------------------------------------------------------------------
    -- ETAPA 7
    -- CRIA TGFTAB
    ------------------------------------------------------------------
    V_ETAPA := '7 - INSERT TGFTAB';

    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE(
        'ETAPA 7 - Criando TGFTAB...'
    );


    FOR R IN (

        SELECT
            NTA.CODTAB,
            NTA.NOMETAB

        FROM TGFNTA NTA

        WHERE EXISTS (

            SELECT 1

            FROM AD_TTKPAUTA_ST P

            WHERE NTA.NOMETAB =
                CASE P.MODBCICMSST

                    WHEN 0 THEN
                        'ST - PRECO TABELADO/' || P.UFDEST

                    WHEN 1 THEN
                        'ST - LISTA NEGATIVA/' || P.UFDEST

                    WHEN 2 THEN
                        'ST - LISTA POSITIVA/' || P.UFDEST

                    WHEN 3 THEN
                        'ST - LISTA NEUTRA/' || P.UFDEST

                    WHEN 5 THEN
                        'ST - PAUTA/' || P.UFDEST

                END
        )

        AND NOT EXISTS (

            SELECT 1

            FROM TGFTAB TAB

            WHERE TAB.CODTAB = NTA.CODTAB

        )

        ORDER BY NTA.CODTAB

    )

    LOOP

        V_MAX_NUTAB := V_MAX_NUTAB + 1;


        INSERT INTO TGFTAB (
            CODTAB,
            CODTABORIG,
            DTALTER,
            DTVIGOR,
            NUTAB
        )
        VALUES (
            R.CODTAB,
            0,
            SYSDATE,
            SYSDATE,
            V_MAX_NUTAB
        );


        V_QTD_TAB := V_QTD_TAB + 1;


        DBMS_OUTPUT.PUT_LINE(
            'TGFTAB criada -> CODTAB: ' ||
            R.CODTAB ||
            ' | NUTAB: ' ||
            V_MAX_NUTAB ||
            ' | ' ||
            R.NOMETAB
        );

    END LOOP;


    DBMS_OUTPUT.PUT_LINE(
        'Total de TGFTAB criadas: ' ||
        V_QTD_TAB
    );


    ------------------------------------------------------------------
    -- ETAPA 8
    -- TGFEXC
    ------------------------------------------------------------------
    V_ETAPA := '8 - MERGE TGFEXC';


    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE(
        'ETAPA 8 - Inserindo/atualizando TGFEXC...'
    );


    MERGE INTO TGFEXC EXC

    USING (

        SELECT
            CODPROD,
            VLR_PAUTA_ST,
            NUTAB

        FROM (

            SELECT
                P.CODPROD,
                P.VLR_PAUTA_ST,
                TAB.NUTAB,

                ROW_NUMBER() OVER (
                    PARTITION BY
                        TAB.NUTAB,
                        P.CODPROD
                    ORDER BY
                        P.DTNEG DESC,
                        P.NUNOTA DESC
                ) AS RN

            FROM AD_TTKPAUTA_ST P


            INNER JOIN TGFNTA NTA
                ON NTA.NOMETAB =
                    CASE P.MODBCICMSST

                        WHEN 0 THEN
                            'ST - PRECO TABELADO/' || P.UFDEST

                        WHEN 1 THEN
                            'ST - LISTA NEGATIVA/' || P.UFDEST

                        WHEN 2 THEN
                            'ST - LISTA POSITIVA/' || P.UFDEST

                        WHEN 3 THEN
                            'ST - LISTA NEUTRA/' || P.UFDEST

                        WHEN 5 THEN
                            'ST - PAUTA/' || P.UFDEST

                    END


            INNER JOIN (

                SELECT
                    CODTAB,
                    NUTAB

                FROM (

                    SELECT
                        T.CODTAB,
                        T.NUTAB,

                        ROW_NUMBER() OVER (
                            PARTITION BY T.CODTAB
                            ORDER BY
                                T.DTVIGOR DESC,
                                T.NUTAB DESC
                        ) AS RN

                    FROM TGFTAB T

                )

                WHERE RN = 1

            ) TAB
                ON TAB.CODTAB = NTA.CODTAB

        )

        WHERE RN = 1

    ) SRC


    ON (
           EXC.NUTAB = SRC.NUTAB
       AND EXC.CODPROD = SRC.CODPROD
       AND EXC.CODLOCAL = 0
       AND EXC.TIPO = 'V'
    )


    WHEN MATCHED THEN

        UPDATE SET
            EXC.VLRVENDA = SRC.VLR_PAUTA_ST


    WHEN NOT MATCHED THEN

        INSERT (
            CODLOCAL,
            CODPROD,
            NUTAB,
            VLRVENDA,
            TIPO
        )

        VALUES (
            0,
            SRC.CODPROD,
            SRC.NUTAB,
            SRC.VLR_PAUTA_ST,
            'V'
        );


    V_QTD_EXC := SQL%ROWCOUNT;


    DBMS_OUTPUT.PUT_LINE(
        'TGFEXC inseridos/atualizados: ' ||
        V_QTD_EXC
    );


    ------------------------------------------------------------------
    -- ETAPA 9
    -- TGFICM
    --
    -- IMPORTANTE:
    -- TGFICM RECEBE CODTAB DA TGFNTA
    -- E NÃO NUTAB DA TGFTAB
    ------------------------------------------------------------------
    V_ETAPA := '9 - MERGE TGFICM';


    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE(
        'ETAPA 9 - Atualizando CODTAB na TGFICM...'
    );


    MERGE INTO TGFICM ICM

    USING (

        SELECT DISTINCT
            ICM2.IDALIQ,
            NTA.CODTAB

        FROM TGFICM ICM2


        INNER JOIN TSIUFS UORI
            ON UORI.CODUF = ICM2.UFORIG


        INNER JOIN TSIUFS UDEST
            ON UDEST.CODUF = ICM2.UFDEST


        INNER JOIN (

            SELECT DISTINCT
                UFORIG,
                UFDEST,
                MODBCICMSST

            FROM AD_TTKPAUTA_ST

        ) P

            ON P.UFORIG = UORI.UF
           AND P.UFDEST = UDEST.UF


        INNER JOIN TGFNTA NTA

            ON NTA.NOMETAB =
                CASE P.MODBCICMSST

                    WHEN 0 THEN
                        'ST - PRECO TABELADO/' || P.UFDEST

                    WHEN 1 THEN
                        'ST - LISTA NEGATIVA/' || P.UFDEST

                    WHEN 2 THEN
                        'ST - LISTA POSITIVA/' || P.UFDEST

                    WHEN 3 THEN
                        'ST - LISTA NEUTRA/' || P.UFDEST

                    WHEN 5 THEN
                        'ST - PAUTA/' || P.UFDEST

                END


        WHERE ICM2.CODTRIB = 10

    ) SRC


    ON (
        ICM.IDALIQ = SRC.IDALIQ
    )


    WHEN MATCHED THEN

        UPDATE SET
            ICM.CODTAB = SRC.CODTAB;


    V_QTD_ICM := SQL%ROWCOUNT;


    DBMS_OUTPUT.PUT_LINE(
        'TGFICM atualizadas: ' ||
        V_QTD_ICM
    );


    ------------------------------------------------------------------
    -- RESULTADO FINAL
    ------------------------------------------------------------------
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('==============================================');
    DBMS_OUTPUT.PUT_LINE('PROCESSAMENTO CONCLUIDO');
    DBMS_OUTPUT.PUT_LINE('==============================================');

    DBMS_OUTPUT.PUT_LINE(
        'AD_TTKPAUTA_ST : ' || V_QTD_BASE
    );

    DBMS_OUTPUT.PUT_LINE(
        'TGFNTA criadas  : ' || V_QTD_NTA
    );

    DBMS_OUTPUT.PUT_LINE(
        'TGFTAB criadas  : ' || V_QTD_TAB
    );

    DBMS_OUTPUT.PUT_LINE(
        'TGFEXC afetadas : ' || V_QTD_EXC
    );

    DBMS_OUTPUT.PUT_LINE(
        'TGFICM afetadas : ' || V_QTD_ICM
    );

    DBMS_OUTPUT.PUT_LINE('==============================================');


    ------------------------------------------------------------------
    -- DURANTE O DEBUG NÃO EXECUTA COMMIT AUTOMATICAMENTE
    ------------------------------------------------------------------
    DBMS_OUTPUT.PUT_LINE('');

    DBMS_OUTPUT.PUT_LINE(
        'ATENCAO: COMMIT NAO EXECUTADO AUTOMATICAMENTE.'
    );

    DBMS_OUTPUT.PUT_LINE(
        'Valide os registros e depois execute COMMIT manualmente.'
    );


EXCEPTION

    WHEN OTHERS THEN

        DBMS_OUTPUT.PUT_LINE('');
        DBMS_OUTPUT.PUT_LINE('==============================================');
        DBMS_OUTPUT.PUT_LINE('ERRO NA PROCEDURE');
        DBMS_OUTPUT.PUT_LINE('==============================================');

        DBMS_OUTPUT.PUT_LINE(
            'ETAPA: ' || V_ETAPA
        );

        DBMS_OUTPUT.PUT_LINE(
            'ERRO: ' || SQLERRM
        );

        DBMS_OUTPUT.PUT_LINE(
            'CODIGO: ' || SQLCODE
        );

        DBMS_OUTPUT.PUT_LINE(
            DBMS_UTILITY.FORMAT_ERROR_BACKTRACE
        );

        DBMS_OUTPUT.PUT_LINE('==============================================');

        RAISE;

END;
/


SET SERVEROUTPUT ON;

BEGIN
    STP_AD_GERA_TABELA_ST;
END;
/