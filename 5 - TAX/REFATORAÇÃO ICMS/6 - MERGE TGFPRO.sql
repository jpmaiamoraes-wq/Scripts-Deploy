MERGE INTO TGFPRO PRO
USING (

    WITH DADOS_EMPRESA AS (
        /* =====================================================
           1. REGRA DEFINIDA POR EMPRESA / NCM / CEST / CAMPO

           Para CST 10, 30 e 70, o CEST passa a fazer parte
           da chave da regra.

           Para os demais CSTs, CEST_REGRA =
           'DESCONSIDERA_CEST'.
           ===================================================== */
        SELECT
            AD.CPFCNPJORIG,
            AD.NCM,
            AD.CEST_REGRA,
            AD.CAMPO_ATUALIZAR,
            TO_NUMBER(TRIM(AD.GRUPOICMS_NOVO)) AS GRUPOICMS_NOVO,

            MAX(AD.DATA_FONTE)      AS DATA_FONTE,
            MAX(AD.SEQUENCIA_FONTE) AS SEQUENCIA_FONTE,
            MAX(AD.CHAVE_FONTE)     AS CHAVE_FONTE

        FROM AD_PRODUTOS AD

        WHERE AD.STATUS = 'OK'
          AND AD.CAMPO_ATUALIZAR IN (
                'GRUPOICMS',
                'GRUPOICMS2'
              )
          AND AD.GRUPOICMS_NOVO IS NOT NULL

          /*
              REGRA DE SEPARAÇÃO ENTRE SCRIPT 6 E SCRIPT 7

              A decisão é GLOBAL (toda a AD_TTKPITI), não por NCM.

              A TGFPRO só é atualizada quando NÃO existe nenhuma
              linha com STATUS_TGFPEM <> 'OK' na AD_TTKPITI.

              Se existir pelo menos uma linha diferente de 'OK',
              este script não atualiza nada e TODOS os NCMs são
              gravados por empresa na TGFPEM pelo script 7
              (INSERT TGFPEM), mesmo os sem divergência.
              Assim o usuário mantém as regras em uma única tabela.

              O CST NÃO é considerado nesta decisão.

              ATENÇÃO: esta condição deve ser o inverso exato da
              utilizada no script 7 (DADOS_SEM_DIVERGENCIA).
          */
          AND NOT EXISTS (
                SELECT 1
                FROM AD_TTKPITI T
                WHERE NVL(T.STATUS_TGFPEM, 'OK') <> 'OK'
          )

        GROUP BY
            AD.CPFCNPJORIG,
            AD.NCM,
            AD.CEST_REGRA,
            AD.CAMPO_ATUALIZAR,
            TO_NUMBER(TRIM(AD.GRUPOICMS_NOVO))
    ),


    CONTAGEM_GRUPOS AS (
        /* =====================================================
           2. CONTA QUANTAS EMPRESAS UTILIZAM CADA GRUPO
              DENTRO DO MESMO NCM + CEST + CAMPO.
           ===================================================== */
        SELECT
            D.NCM,
            D.CEST_REGRA,
            D.CAMPO_ATUALIZAR,
            D.GRUPOICMS_NOVO,

            COUNT(DISTINCT D.CPFCNPJORIG) AS QTD_EMPRESAS,

            MAX(D.DATA_FONTE)      AS DATA_FONTE,
            MAX(D.SEQUENCIA_FONTE) AS SEQUENCIA_FONTE,
            MAX(D.CHAVE_FONTE)     AS CHAVE_FONTE

        FROM DADOS_EMPRESA D

        GROUP BY
            D.NCM,
            D.CEST_REGRA,
            D.CAMPO_ATUALIZAR,
            D.GRUPOICMS_NOVO
    ),


    GRUPOS_RANKEADOS AS (
        /* =====================================================
           3. RANQUEIA OS GRUPOS POR NCM + CEST + CAMPO.

           DENSE_RANK continua proposital:
           empate entre grupos do mesmo CEST não é assumido
           automaticamente.
           ===================================================== */
        SELECT
            C.NCM,
            C.CEST_REGRA,
            C.CAMPO_ATUALIZAR,
            C.GRUPOICMS_NOVO,
            C.QTD_EMPRESAS,
            C.DATA_FONTE,
            C.SEQUENCIA_FONTE,
            C.CHAVE_FONTE,

            DENSE_RANK() OVER (
                PARTITION BY
                    C.NCM,
                    C.CEST_REGRA,
                    C.CAMPO_ATUALIZAR

                ORDER BY
                    C.QTD_EMPRESAS DESC
            ) AS RN_PRIORIDADE

        FROM CONTAGEM_GRUPOS C
    ),


    ANALISE_PADRAO AS (
        /* =====================================================
           4. IDENTIFICA O GRUPO VÁLIDO PARA CADA
              NCM + CEST + CAMPO.
           ===================================================== */
        SELECT
            R.NCM,
            R.CEST_REGRA,
            R.CAMPO_ATUALIZAR,

            COUNT(
                CASE
                    WHEN R.RN_PRIORIDADE = 1
                        THEN 1
                END
            ) AS QTD_GRUPOS_PRIMEIRO,

            MAX(
                CASE
                    WHEN R.RN_PRIORIDADE = 1
                        THEN R.GRUPOICMS_NOVO
                END
            ) AS GRUPO_CANDIDATO,

            MAX(
                CASE
                    WHEN R.RN_PRIORIDADE = 1
                        THEN R.QTD_EMPRESAS
                END
            ) AS QTD_EMPRESAS_PADRAO,

            MAX(
                CASE
                    WHEN R.RN_PRIORIDADE = 1
                        THEN R.DATA_FONTE
                END
            ) AS DATA_FONTE,

            MAX(
                CASE
                    WHEN R.RN_PRIORIDADE = 1
                        THEN R.SEQUENCIA_FONTE
                END
            ) AS SEQUENCIA_FONTE,

            MAX(
                CASE
                    WHEN R.RN_PRIORIDADE = 1
                        THEN R.CHAVE_FONTE
                END
            ) AS CHAVE_FONTE

        FROM GRUPOS_RANKEADOS R

        GROUP BY
            R.NCM,
            R.CEST_REGRA,
            R.CAMPO_ATUALIZAR
    ),


    PADROES_VALIDOS AS (
        /* =====================================================
           5. SOMENTE CHAVES SEM EMPATE.
           ===================================================== */
        SELECT
            A.NCM,
            A.CEST_REGRA,
            A.CAMPO_ATUALIZAR,
            A.GRUPO_CANDIDATO AS GRUPOICMS_NOVO,
            A.DATA_FONTE,
            A.SEQUENCIA_FONTE,
            A.CHAVE_FONTE

        FROM ANALISE_PADRAO A

        WHERE A.QTD_GRUPOS_PRIMEIRO = 1
    ),


    PRODUTOS_CANDIDATOS AS (
        /* =====================================================
           6. ESCOLHE A REGRA PARA CADA PRODUTO.

           Prioridade:
           1) NCM + CEST exato;
           2) regra que desconsidera CEST;
           3) se não houver nenhuma das anteriores, usa a
              primeira regra disponível pelo mesmo critério
              de recência já utilizado no mapeamento.
           ===================================================== */
        SELECT
            P.CODPROD,
            PV.CAMPO_ATUALIZAR,
            PV.GRUPOICMS_NOVO,

            ROW_NUMBER() OVER (
                PARTITION BY
                    P.CODPROD,
                    PV.CAMPO_ATUALIZAR

                ORDER BY
                    CASE
                        WHEN PV.CEST_REGRA <> 'DESCONSIDERA_CEST'
                         AND PV.CEST_REGRA =
                             NVL(TRIM(TO_CHAR(P.CODESPECST)), 'SEM_CEST')
                            THEN 1

                        WHEN PV.CEST_REGRA = 'DESCONSIDERA_CEST'
                            THEN 2

                        ELSE 3
                    END,

                    PV.DATA_FONTE DESC NULLS LAST,
                    PV.SEQUENCIA_FONTE DESC NULLS LAST,
                    PV.CHAVE_FONTE DESC NULLS LAST,
                    PV.CEST_REGRA
            ) AS RN

        FROM TGFPRO P

        INNER JOIN PADROES_VALIDOS PV
            ON PV.NCM = P.NCM
    ),


    REGRA_PRODUTO AS (
        SELECT
            C.CODPROD,
            C.CAMPO_ATUALIZAR,
            C.GRUPOICMS_NOVO

        FROM PRODUTOS_CANDIDATOS C

        WHERE C.RN = 1
    ),


    PADRAO_PRODUTO AS (
        /* =====================================================
           7. TRANSFORMA AS REGRAS ESCOLHIDAS EM UMA LINHA
              POR PRODUTO.
           ===================================================== */
        SELECT
            R.CODPROD,

            MAX(
                CASE
                    WHEN R.CAMPO_ATUALIZAR = 'GRUPOICMS'
                    THEN R.GRUPOICMS_NOVO
                END
            ) AS GRUPOICMS_NOVO,

            MAX(
                CASE
                    WHEN R.CAMPO_ATUALIZAR = 'GRUPOICMS2'
                    THEN R.GRUPOICMS_NOVO
                END
            ) AS GRUPOICMS2_NOVO

        FROM REGRA_PRODUTO R

        GROUP BY
            R.CODPROD
    )

    SELECT
        P.CODPROD,
        P.GRUPOICMS_NOVO,
        P.GRUPOICMS2_NOVO

    FROM PADRAO_PRODUTO P

) SRC

ON (
    PRO.CODPROD = SRC.CODPROD
)

WHEN MATCHED THEN
    UPDATE SET

        PRO.GRUPOICMS =
            CASE
                WHEN SRC.GRUPOICMS_NOVO IS NOT NULL
                    THEN SRC.GRUPOICMS_NOVO
                ELSE PRO.GRUPOICMS
            END,

        PRO.GRUPOICMS2 =
            CASE
                WHEN SRC.GRUPOICMS2_NOVO IS NOT NULL
                    THEN SRC.GRUPOICMS2_NOVO
                ELSE PRO.GRUPOICMS2
            END

    WHERE
           (
               SRC.GRUPOICMS_NOVO IS NOT NULL

               AND DECODE(
                       PRO.GRUPOICMS,
                       SRC.GRUPOICMS_NOVO,
                       0,
                       1
                   ) = 1
           )

        OR (
               SRC.GRUPOICMS2_NOVO IS NOT NULL

               AND DECODE(
                       PRO.GRUPOICMS2,
                       SRC.GRUPOICMS2_NOVO,
                       0,
                       1
                   ) = 1
           );
