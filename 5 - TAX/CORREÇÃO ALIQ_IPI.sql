MERGE INTO TGFPRO PRO
USING (
    WITH MOVIMENTACOES AS (
        SELECT
            I.CODPROD,
            C.NUNOTA,
            C.DTNEG,
            C.TIPMOV,
            I.SEQUENCIA,
            I.ALIQIPI,
            I.CSTIPI,
            IPI2.CODIPI,

            ROW_NUMBER() OVER (
                PARTITION BY I.CODPROD
                ORDER BY
                    C.DTNEG DESC,
                    C.NUNOTA DESC,
                    I.SEQUENCIA DESC
            ) AS RN

        FROM TGFITE I

        JOIN TGFCAB C
          ON C.NUNOTA = I.NUNOTA

        LEFT JOIN (
            SELECT
                PERCENTUAL,
                MIN(CODIPI) AS CODIPI
            FROM TGFIPI
            GROUP BY PERCENTUAL
        ) IPI2
          ON IPI2.PERCENTUAL = I.ALIQIPI

        WHERE C.TIPMOV IN ('C', 'E', 'V', 'D')
        --and I.CODPROD = 380917 
    )

    SELECT
        CODPROD,
        NUNOTA,
        DTNEG,
        TIPMOV,
        ALIQIPI,
        CSTIPI,

        CASE
            WHEN NVL(ALIQIPI, 0) > 0
                THEN CODIPI
            ELSE NULL
        END AS CODIPI,

        CASE
            WHEN NVL(ALIQIPI, 0) <= 0
                THEN -1

            WHEN TIPMOV = 'C' THEN
                CASE TO_NUMBER(CSTIPI)
                    WHEN 50 THEN 0
                    WHEN 51 THEN 1
                    WHEN 52 THEN 2
                    WHEN 53 THEN 3
                    WHEN 54 THEN 4
                    WHEN 55 THEN 5
                    WHEN 99 THEN 49
                    ELSE NVL(TO_NUMBER(CSTIPI), -1)
                END

            WHEN TIPMOV = 'E'
                THEN NVL(TO_NUMBER(CSTIPI), -1)

            ELSE NULL
        END AS CSTIPIENT_NOVO,

        CASE
            WHEN NVL(ALIQIPI, 0) <= 0
                THEN -1

            WHEN TIPMOV IN ('V', 'D')
                THEN NVL(TO_NUMBER(CSTIPI), -1)

            ELSE NULL
        END AS CSTIPISAI_NOVO

    FROM MOVIMENTACOES
    WHERE RN = 1
) DADOS
ON (DADOS.CODPROD = PRO.CODPROD)

WHEN MATCHED THEN
    UPDATE SET
        PRO.CODIPI = DADOS.CODIPI,

        PRO.CSTIPIENT =
            CASE
                WHEN NVL(DADOS.ALIQIPI, 0) <= 0
                    THEN -1

                WHEN DADOS.TIPMOV IN ('C', 'E')
                    THEN DADOS.CSTIPIENT_NOVO

                ELSE PRO.CSTIPIENT
            END,

        PRO.CSTIPISAI =
            CASE
                WHEN NVL(DADOS.ALIQIPI, 0) <= 0
                    THEN -1

                WHEN DADOS.TIPMOV IN ('V', 'D')
                    THEN DADOS.CSTIPISAI_NOVO

                ELSE PRO.CSTIPISAI
            END;

UPDATE TGFPRO P
SET 
    P.TEMIPICOMPRA = CASE
        WHEN NVL(P.CSTIPIENT, -1) <> -1 THEN 'S'
        ELSE 'N'
    END,

    P.TEMIPIVENDA = CASE
        WHEN NVL(P.CSTIPISAI, -1) <> -1 THEN 'S'
        ELSE 'N'
    END,

    P.CSTIPIENT = CASE
        WHEN P.CSTIPIENT IS NULL 
        THEN -1
        ELSE P.CSTIPIENT
    END,

    P.CSTIPISAI = CASE
        WHEN P.CSTIPISAI IS NULL 
        THEN -1
        ELSE P.CSTIPISAI
    END
WHERE 
       NVL(P.TEMIPICOMPRA, 'X') <> CASE
            WHEN NVL(P.CSTIPIENT, -1) <> -1 THEN 'S'
            ELSE 'N'
        END
    OR NVL(P.TEMIPIVENDA, 'X') <> CASE
            WHEN NVL(P.CSTIPISAI, -1) <> -1 THEN 'S'
            ELSE 'N'
        END
    OR (
        P.CSTIPIENT IS NULL
    )
    OR (
        P.CSTIPISAI IS NULL
    );