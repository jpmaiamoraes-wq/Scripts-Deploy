MERGE INTO TGFPRO PRO
USING (

    WITH DADOS_EMPRESA AS (
        /* =====================================================
           1. REGRA DEFINIDA POR EMPRESA / NCM / CAMPO

           Trabalha somente com registros já validados.
           ===================================================== */
        SELECT DISTINCT
            AD.CPFCNPJORIG,
            AD.NCM,
            AD.CAMPO_ATUALIZAR,
            TO_NUMBER(TRIM(AD.GRUPOICMS_NOVO)) AS GRUPOICMS_NOVO

        FROM AD_PRODUTOS AD

        WHERE AD.STATUS = 'OK'
          AND AD.CAMPO_ATUALIZAR IN (
                'GRUPOICMS',
                'GRUPOICMS2'
              )
          AND AD.GRUPOICMS_NOVO IS NOT NULL
    ),


    CONTAGEM_GRUPOS AS (
        /* =====================================================
           2. CONTA QUANTAS EMPRESAS UTILIZAM CADA GRUPO

           Exemplo:

           NCM      CAMPO       GRUPO   EMPRESAS
           123      GRUPOICMS   10      3
           123      GRUPOICMS   20      1
           ===================================================== */
        SELECT
            D.NCM,
            D.CAMPO_ATUALIZAR,
            D.GRUPOICMS_NOVO,

            COUNT(DISTINCT D.CPFCNPJORIG) AS QTD_EMPRESAS

        FROM DADOS_EMPRESA D

        GROUP BY
            D.NCM,
            D.CAMPO_ATUALIZAR,
            D.GRUPOICMS_NOVO
    ),


    GRUPOS_RANKEADOS AS (
        /* =====================================================
           3. RANQUEIA OS GRUPOS PELA QUANTIDADE DE EMPRESAS

           DENSE_RANK é proposital.

           Se dois grupos tiverem a mesma quantidade máxima,
           ambos recebem RN = 1 e caracterizamos empate.
           ===================================================== */
        SELECT
            C.NCM,
            C.CAMPO_ATUALIZAR,
            C.GRUPOICMS_NOVO,
            C.QTD_EMPRESAS,

            DENSE_RANK() OVER (
                PARTITION BY
                    C.NCM,
                    C.CAMPO_ATUALIZAR

                ORDER BY
                    C.QTD_EMPRESAS DESC
            ) AS RN_PRIORIDADE

        FROM CONTAGEM_GRUPOS C
    ),


    ANALISE_PADRAO AS (
        /* =====================================================
           4. IDENTIFICA SE EXISTE UM VENCEDOR ÚNICO

           QTD_GRUPOS_PRIMEIRO = 1
               -> existe vencedor claro.

           QTD_GRUPOS_PRIMEIRO > 1
               -> houve empate.
           ===================================================== */
        SELECT
            R.NCM,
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

            COUNT(*) AS QTD_GRUPOS_EXISTENTES

        FROM GRUPOS_RANKEADOS R

        GROUP BY
            R.NCM,
            R.CAMPO_ATUALIZAR
    ),


    PADROES_VALIDOS AS (
        /* =====================================================
           5. SOMENTE CAMPOS SEM EMPATE

           Se houver empate, o campo simplesmente não entra
           no MERGE da TGFPRO.
           ===================================================== */
        SELECT
            A.NCM,
            A.CAMPO_ATUALIZAR,
            A.GRUPO_CANDIDATO AS GRUPOICMS_NOVO,
            A.QTD_EMPRESAS_PADRAO,
            A.QTD_GRUPOS_EXISTENTES

        FROM ANALISE_PADRAO A

        WHERE A.QTD_GRUPOS_PRIMEIRO = 1
    ),


    PADRAO_NCM AS (
        /* =====================================================
           6. COLOCA GRUPOICMS E GRUPOICMS2 NA MESMA LINHA
           ===================================================== */
        SELECT
            P.NCM,

            MAX(
                CASE
                    WHEN P.CAMPO_ATUALIZAR = 'GRUPOICMS'
                        THEN P.GRUPOICMS_NOVO
                END
            ) AS GRUPOICMS_NOVO,

            MAX(
                CASE
                    WHEN P.CAMPO_ATUALIZAR = 'GRUPOICMS2'
                        THEN P.GRUPOICMS_NOVO
                END
            ) AS GRUPOICMS2_NOVO

        FROM PADROES_VALIDOS P

        GROUP BY
            P.NCM
    )


    /* =========================================================
       7. TRANSFORMA O PADRÃO POR NCM EM PADRÃO POR PRODUTO
       ========================================================= */
    SELECT
        P.CODPROD,
        PAD.GRUPOICMS_NOVO,
        PAD.GRUPOICMS2_NOVO

    FROM TGFPRO P

    INNER JOIN PADRAO_NCM PAD
        ON PAD.NCM = P.NCM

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