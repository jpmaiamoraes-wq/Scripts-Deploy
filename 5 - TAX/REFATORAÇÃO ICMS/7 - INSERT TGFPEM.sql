INSERT INTO TGFPEM (
    CODEMP,
    CODPROD,
    USOPROD,
    TEMICMS,
    CALCDIFAL,
    TIPSUBST,
    GRUPOICMS,
    GRUPOICMS2
)

WITH DADOS_EMPRESA AS (
    /*
        Consolida a regra definida para cada:

        EMPRESA
        NCM
        CAMPO

        Somente registros confiáveis.
    */
    SELECT
        AD.CPFCNPJORIG,
        AD.NCM,

        MAX(
            CASE
                WHEN AD.CAMPO_ATUALIZAR = 'GRUPOICMS'
                    THEN TO_NUMBER(TRIM(AD.GRUPOICMS_NOVO))
            END
        ) AS GRUPOICMS_NOVO,

        MAX(
            CASE
                WHEN AD.CAMPO_ATUALIZAR = 'GRUPOICMS2'
                    THEN TO_NUMBER(TRIM(AD.GRUPOICMS_NOVO))
            END
        ) AS GRUPOICMS2_NOVO

    FROM AD_PRODUTOS AD

    WHERE AD.STATUS = 'OK'
      AND AD.CAMPO_ATUALIZAR IN (
            'GRUPOICMS',
            'GRUPOICMS2'
          )
      AND AD.GRUPOICMS_NOVO IS NOT NULL

    GROUP BY
        AD.CPFCNPJORIG,
        AD.NCM

    /*
        Segurança adicional:

        Não permite que, por algum motivo, existam dois
        grupos diferentes para a mesma empresa/NCM/campo.
    */
    HAVING COUNT(
               DISTINCT CASE
                   WHEN AD.CAMPO_ATUALIZAR = 'GRUPOICMS'
                       THEN TO_NUMBER(TRIM(AD.GRUPOICMS_NOVO))
               END
           ) <= 1

       AND COUNT(
               DISTINCT CASE
                   WHEN AD.CAMPO_ATUALIZAR = 'GRUPOICMS2'
                       THEN TO_NUMBER(TRIM(AD.GRUPOICMS_NOVO))
               END
           ) <= 1
)

SELECT
    EMP.CODEMP,
    PRO.CODPROD,
    PRO.USOPROD,

    'S' AS TEMICMS,
    'S' AS CALCDIFAL,
    'N' AS TIPSUBST,

    /*
        Só grava GRUPOICMS na TGFPEM
        quando ele for diferente da regra geral.
    */
    CASE
        WHEN D.GRUPOICMS_NOVO IS NOT NULL
         AND DECODE(
                 D.GRUPOICMS_NOVO,
                 PRO.GRUPOICMS,
                 0,
                 1
             ) = 1
            THEN D.GRUPOICMS_NOVO
        ELSE NULL
    END AS GRUPOICMS,

    /*
        Mesma lógica para GRUPOICMS2.
    */
    CASE
        WHEN D.GRUPOICMS2_NOVO IS NOT NULL
         AND DECODE(
                 D.GRUPOICMS2_NOVO,
                 PRO.GRUPOICMS2,
                 0,
                 1
             ) = 1
            THEN D.GRUPOICMS2_NOVO
        ELSE NULL
    END AS GRUPOICMS2

FROM DADOS_EMPRESA D

INNER JOIN TSIEMP EMP
    ON EMP.CGC = D.CPFCNPJORIG

INNER JOIN TGFPRO PRO
    ON PRO.NCM = D.NCM

WHERE NOT EXISTS (
    SELECT 1
    FROM TGFPEM PEM
    WHERE PEM.CODEMP  = EMP.CODEMP
      AND PEM.CODPROD = PRO.CODPROD
)

AND (
       (
           D.GRUPOICMS_NOVO IS NOT NULL

           AND DECODE(
                   D.GRUPOICMS_NOVO,
                   PRO.GRUPOICMS,
                   0,
                   1
               ) = 1
       )

    OR (
           D.GRUPOICMS2_NOVO IS NOT NULL

           AND DECODE(
                   D.GRUPOICMS2_NOVO,
                   PRO.GRUPOICMS2,
                   0,
                   1
               ) = 1
       )
);