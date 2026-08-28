MERGE INTO TGFPEM PEM

USING (

    WITH DADOS_EMPRESA AS (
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

        PRO.GRUPOICMS  AS GRUPOICMS_PADRAO,
        PRO.GRUPOICMS2 AS GRUPOICMS2_PADRAO,

        D.GRUPOICMS_NOVO,
        D.GRUPOICMS2_NOVO

    FROM DADOS_EMPRESA D

    INNER JOIN TSIEMP EMP
        ON EMP.CGC = D.CPFCNPJORIG

    INNER JOIN TGFPRO PRO
        ON PRO.NCM = D.NCM

) SRC

ON (
       PEM.CODEMP  = SRC.CODEMP
   AND PEM.CODPROD = SRC.CODPROD
)

WHEN MATCHED THEN
    UPDATE SET

        /*
            Se a regra específica for diferente da TGFPRO,
            mantém a exceção.

            Se for igual à TGFPRO, remove a redundância
            colocando NULL.
        */
        PEM.GRUPOICMS =
            CASE
                WHEN SRC.GRUPOICMS_NOVO IS NULL
                    THEN PEM.GRUPOICMS

                WHEN DECODE(
                         SRC.GRUPOICMS_NOVO,
                         SRC.GRUPOICMS_PADRAO,
                         0,
                         1
                     ) = 1
                    THEN SRC.GRUPOICMS_NOVO

                ELSE NULL
            END,

        PEM.GRUPOICMS2 =
            CASE
                WHEN SRC.GRUPOICMS2_NOVO IS NULL
                    THEN PEM.GRUPOICMS2

                WHEN DECODE(
                         SRC.GRUPOICMS2_NOVO,
                         SRC.GRUPOICMS2_PADRAO,
                         0,
                         1
                     ) = 1
                    THEN SRC.GRUPOICMS2_NOVO

                ELSE NULL
            END

    WHERE
           (
               SRC.GRUPOICMS_NOVO IS NOT NULL

               AND DECODE(
                       PEM.GRUPOICMS,

                       CASE
                           WHEN DECODE(
                                    SRC.GRUPOICMS_NOVO,
                                    SRC.GRUPOICMS_PADRAO,
                                    0,
                                    1
                                ) = 1
                               THEN SRC.GRUPOICMS_NOVO

                           ELSE NULL
                       END,

                       0,
                       1
                   ) = 1
           )

        OR (
               SRC.GRUPOICMS2_NOVO IS NOT NULL

               AND DECODE(
                       PEM.GRUPOICMS2,

                       CASE
                           WHEN DECODE(
                                    SRC.GRUPOICMS2_NOVO,
                                    SRC.GRUPOICMS2_PADRAO,
                                    0,
                                    1
                                ) = 1
                               THEN SRC.GRUPOICMS2_NOVO

                           ELSE NULL
                       END,

                       0,
                       1
                   ) = 1
           );