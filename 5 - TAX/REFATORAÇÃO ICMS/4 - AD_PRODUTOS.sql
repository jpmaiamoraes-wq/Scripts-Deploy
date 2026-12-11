CREATE TABLE AD_PRODUTOS
AS
WITH RegrasRankeadas AS (
    SELECT
        AD.CPFCNPJORIG,
        AD.CLASSIFICACAO,
        AD.UFORIG,
        AD.UFDEST,
        AD.NCM,

        CASE
            WHEN AD.CST_COMPARACAO IN (10, 30, 70)
                THEN NVL(TRIM(TO_CHAR(AD.CEST)), 'SEM_CEST')
            ELSE 'DESCONSIDERA_CEST'
        END AS CEST_REGRA,

        CASE
            WHEN AD.CLASSIFICACAO = 'FORA_ESTADO'
                THEN NVL(TO_CHAR(AD.ORIGEM), 'SEM_ORIGEM')
            ELSE 'DESCONSIDERA_ORIGEM'
        END AS ORIGEM_REGRA,

        AD.INDFINAL,
        AD.CST_COMPARACAO,
        AD.TIPORESTRICAO,

        TO_NUMBER(
            TRIM(AD.CODRESTRICAO)
        ) AS CODRESTRICAO,

        AD.MODBCICMS,
        AD.ALIQICMS,
        AD.PERREDBCICMS,
        AD.MVA,
        AD.MODBCICMSST,
        AD.PERREDBCST,
        AD.PERCDIF,
        AD.MOTDESICMS,

        /*
            Campos utilizados para identificar
            qual regra é a mais recente.
        */
        AD.DATA      AS DATA_FONTE,
        AD.SEQUENCIA AS SEQUENCIA_FONTE,
        AD.CHAVE     AS CHAVE_FONTE,
        ROWIDTOCHAR(AD.ROWID) AS ROWID_FONTE,

        ROW_NUMBER() OVER (
            PARTITION BY
                AD.CPFCNPJORIG,
                AD.CLASSIFICACAO,
                AD.UFORIG,
                AD.UFDEST,
                AD.NCM,

                CASE
                    WHEN AD.CST_COMPARACAO IN (10, 30, 70)
                        THEN NVL(TRIM(TO_CHAR(AD.CEST)), 'SEM_CEST')
                    ELSE 'DESCONSIDERA_CEST'
                END,

                CASE
                    WHEN AD.CLASSIFICACAO = 'FORA_ESTADO'
                        THEN NVL(
                            TO_CHAR(AD.ORIGEM),
                            'SEM_ORIGEM'
                        )
                    ELSE 'DESCONSIDERA_ORIGEM'
                END,

                AD.INDFINAL

            ORDER BY
                AD.DATA DESC NULLS LAST,
                AD.SEQUENCIA DESC NULLS LAST,
                AD.CHAVE DESC NULLS LAST,
                AD.ROWID DESC
        ) AS RN

    FROM AD_TTKREGRAS AD

    WHERE AD.INDFINAL IN (0, 1)
      AND AD.CST_COMPARACAO IS NOT NULL
      AND AD.TIPORESTRICAO IS NOT NULL
      AND AD.CODRESTRICAO IS NOT NULL
      AND AD.STATUS_REGRA NOT IN ('OK', 'POSSIVEL ERRO')
),

UltimasRegras AS (
    /*
        Mantém o registro mais recente de cada
        CNPJ, NCM, operação e INDFINAL.
    */
    SELECT
        R.*
    FROM RegrasRankeadas R
    WHERE R.RN = 1
),

ResumoRegras AS (
    /*
        Coloca os dados dos INDFINAL 0 e 1
        na mesma linha.
    */
    SELECT
        R.CPFCNPJORIG,
        R.CLASSIFICACAO,
        R.UFORIG,
        R.UFDEST,
        R.NCM,
        R.CEST_REGRA,
        R.ORIGEM_REGRA,

        MAX(
            CASE
                WHEN R.INDFINAL = 0 THEN 1
                ELSE 0
            END
        ) AS POSSUI_INDFINAL_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 1 THEN 1
                ELSE 0
            END
        ) AS POSSUI_INDFINAL_1,

        /* INDFINAL 0 */

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                    THEN R.CST_COMPARACAO
            END
        ) AS CST_INDFINAL_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                    THEN R.TIPORESTRICAO
            END
        ) AS TIPORESTRICAO_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                    THEN R.CODRESTRICAO
            END
        ) AS CODRESTRICAO_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                    THEN R.MODBCICMS
            END
        ) AS MODBCICMS_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                    THEN R.ALIQICMS
            END
        ) AS ALIQICMS_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                    THEN R.PERREDBCICMS
            END
        ) AS PERREDBCICMS_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                    THEN R.MVA
            END
        ) AS MVA_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                    THEN R.MODBCICMSST
            END
        ) AS MODBCICMSST_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                    THEN R.PERREDBCST
            END
        ) AS PERREDBCST_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                    THEN R.PERCDIF
            END
        ) AS PERCDIF_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                    THEN R.MOTDESICMS
            END
        ) AS MOTDESICMS_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                    THEN R.DATA_FONTE
            END
        ) AS DATA_FONTE_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                    THEN R.SEQUENCIA_FONTE
            END
        ) AS SEQUENCIA_FONTE_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                    THEN R.CHAVE_FONTE
            END
        ) AS CHAVE_FONTE_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                    THEN R.ROWID_FONTE
            END
        ) AS ROWID_FONTE_0,

        /* INDFINAL 1 */

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                    THEN R.CST_COMPARACAO
            END
        ) AS CST_INDFINAL_1,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                    THEN R.TIPORESTRICAO
            END
        ) AS TIPORESTRICAO_1,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                    THEN R.CODRESTRICAO
            END
        ) AS CODRESTRICAO_1,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                    THEN R.MODBCICMS
            END
        ) AS MODBCICMS_1,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                    THEN R.ALIQICMS
            END
        ) AS ALIQICMS_1,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                    THEN R.PERREDBCICMS
            END
        ) AS PERREDBCICMS_1,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                    THEN R.MVA
            END
        ) AS MVA_1,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                    THEN R.MODBCICMSST
            END
        ) AS MODBCICMSST_1,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                    THEN R.PERREDBCST
            END
        ) AS PERREDBCST_1,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                    THEN R.PERCDIF
            END
        ) AS PERCDIF_1,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                    THEN R.MOTDESICMS
            END
        ) AS MOTDESICMS_1,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                    THEN R.DATA_FONTE
            END
        ) AS DATA_FONTE_1,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                    THEN R.SEQUENCIA_FONTE
            END
        ) AS SEQUENCIA_FONTE_1,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                    THEN R.CHAVE_FONTE
            END
        ) AS CHAVE_FONTE_1,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                    THEN R.ROWID_FONTE
            END
        ) AS ROWID_FONTE_1

    FROM UltimasRegras R

    GROUP BY
        R.CPFCNPJORIG,
        R.CLASSIFICACAO,
        R.UFORIG,
        R.UFDEST,
        R.NCM,
        R.CEST_REGRA,
        R.ORIGEM_REGRA
),

VerificaTGFICM AS (
    /*
        Verifica se o CST 00 do INDFINAL 0
        já está cadastrado na TGFICM.
    */
    SELECT
        R.*,

        CASE
            WHEN R.POSSUI_INDFINAL_0 = 1
             AND R.POSSUI_INDFINAL_1 = 1
             AND R.CST_INDFINAL_0 = 0

             AND EXISTS (
                    SELECT 1
                    FROM TGFICM ICM

                    INNER JOIN TSIUFS UORI
                        ON UORI.CODUF = ICM.UFORIG

                    INNER JOIN TSIUFS UDES
                        ON UDES.CODUF = ICM.UFDEST

                    WHERE UORI.UF = R.UFORIG
                      AND UDES.UF = R.UFDEST

                      AND TO_NUMBER(
                              NVL(ICM.CODTRIB, ICM.CSOSN)
                          ) = 0
                          
                     AND NVL(ICM.ALIQUOTA, 0)
                         = NVL(R.ALIQICMS_0, 0)
                 )
                THEN 1
            ELSE 0
        END AS CST_00_EXISTE_TGFICM

    FROM ResumoRegras R
),

RegrasGeradas AS (
    /*
        1. Somente INDFINAL 0:
           cria regra geral com o grupo do 0.
    */
    SELECT
        R.CPFCNPJORIG,
        R.CLASSIFICACAO,
        R.NCM,
        R.CEST_REGRA,
        R.UFORIG,
        R.UFDEST,
        R.ORIGEM_REGRA,

        R.CST_INDFINAL_0 AS CST_A_CRIAR,

        R.TIPORESTRICAO_0 AS TIPRESTRICAO_INSERT,
        R.CODRESTRICAO_0  AS CODRESTRICAO_INSERT,

        'S' AS TIPRESTRICAO2_INSERT,
        -1  AS CODRESTRICAO2_INSERT,

        R.MODBCICMS_0    AS MODBCICMS,
        R.ALIQICMS_0     AS ALIQICMS,
        R.PERREDBCICMS_0 AS PERREDBCICMS,
        R.MVA_0           AS MVA,
        R.MODBCICMSST_0   AS MODBCICMSST,
        R.PERREDBCST_0    AS PERREDBCST,
        R.PERCDIF_0       AS PERCDIF,
        R.MOTDESICMS_0    AS MOTDESICMS,

        R.DATA_FONTE_0      AS DATA_FONTE,
        R.SEQUENCIA_FONTE_0 AS SEQUENCIA_FONTE,
        R.CHAVE_FONTE_0     AS CHAVE_FONTE,
        R.ROWID_FONTE_0     AS ROWID_FONTE

    FROM VerificaTGFICM R

    WHERE R.POSSUI_INDFINAL_0 = 1
      AND R.POSSUI_INDFINAL_1 = 0
      AND R.TIPORESTRICAO_0 IS NOT NULL
      AND R.CODRESTRICAO_0 IS NOT NULL

    UNION ALL

    /*
        2. Somente INDFINAL 1:
           cria regra geral com o grupo do 1.
    */
    SELECT
        R.CPFCNPJORIG,
        R.CLASSIFICACAO,
        R.NCM,
        R.CEST_REGRA,
        R.UFORIG,
        R.UFDEST,
        R.ORIGEM_REGRA,

        R.CST_INDFINAL_1 AS CST_A_CRIAR,

        R.TIPORESTRICAO_1 AS TIPRESTRICAO_INSERT,
        R.CODRESTRICAO_1  AS CODRESTRICAO_INSERT,

        'S' AS TIPRESTRICAO2_INSERT,
        -1  AS CODRESTRICAO2_INSERT,

        R.MODBCICMS_1    AS MODBCICMS,
        R.ALIQICMS_1     AS ALIQICMS,
        R.PERREDBCICMS_1 AS PERREDBCICMS,
        R.MVA_1           AS MVA,
        R.MODBCICMSST_1   AS MODBCICMSST,
        R.PERREDBCST_1    AS PERREDBCST,
        R.PERCDIF_1       AS PERCDIF,
        R.MOTDESICMS_1    AS MOTDESICMS,

        R.DATA_FONTE_1      AS DATA_FONTE,
        R.SEQUENCIA_FONTE_1 AS SEQUENCIA_FONTE,
        R.CHAVE_FONTE_1     AS CHAVE_FONTE,
        R.ROWID_FONTE_1     AS ROWID_FONTE

    FROM VerificaTGFICM R

    WHERE R.POSSUI_INDFINAL_0 = 0
      AND R.POSSUI_INDFINAL_1 = 1
      AND R.TIPORESTRICAO_1 IS NOT NULL
      AND R.CODRESTRICAO_1 IS NOT NULL

    UNION ALL

    /*
        3. Existem INDFINAL 0 e 1:
           cria a regra geral com o grupo do 0.

           Não recria a regra quando o CST do 0 for 00
           e ele já existir na TGFICM.
    */
    SELECT
        R.CPFCNPJORIG,
        R.CLASSIFICACAO,
        R.NCM,
        R.CEST_REGRA,
        R.UFORIG,
        R.UFDEST,
        R.ORIGEM_REGRA,

        R.CST_INDFINAL_0 AS CST_A_CRIAR,

        R.TIPORESTRICAO_0 AS TIPRESTRICAO_INSERT,
        R.CODRESTRICAO_0  AS CODRESTRICAO_INSERT,

        'S' AS TIPRESTRICAO2_INSERT,
        -1  AS CODRESTRICAO2_INSERT,

        R.MODBCICMS_0    AS MODBCICMS,
        R.ALIQICMS_0     AS ALIQICMS,
        R.PERREDBCICMS_0 AS PERREDBCICMS,
        R.MVA_0           AS MVA,
        R.MODBCICMSST_0   AS MODBCICMSST,
        R.PERREDBCST_0    AS PERREDBCST,
        R.PERCDIF_0       AS PERCDIF,
        R.MOTDESICMS_0    AS MOTDESICMS,

        R.DATA_FONTE_0      AS DATA_FONTE,
        R.SEQUENCIA_FONTE_0 AS SEQUENCIA_FONTE,
        R.CHAVE_FONTE_0     AS CHAVE_FONTE,
        R.ROWID_FONTE_0     AS ROWID_FONTE

    FROM VerificaTGFICM R

    WHERE R.POSSUI_INDFINAL_0 = 1
      AND R.POSSUI_INDFINAL_1 = 1
      AND R.CST_00_EXISTE_TGFICM = 0
      AND R.TIPORESTRICAO_0 IS NOT NULL
      AND R.CODRESTRICAO_0 IS NOT NULL

    UNION ALL

    /*
        4. Existem INDFINAL 0 e 1 com CSTs diferentes:
           cria a regra específica de consumidor final.

           Os parâmetros são do INDFINAL 1.

           A segunda restrição recebe sempre o grupo
           principal do INDFINAL 0.
    */
    SELECT
        R.CPFCNPJORIG,
        R.CLASSIFICACAO,
        R.NCM,
        R.CEST_REGRA,
        R.UFORIG,
        R.UFDEST,
        R.ORIGEM_REGRA,

        R.CST_INDFINAL_1 AS CST_A_CRIAR,

        'N' AS TIPRESTRICAO_INSERT,
        -1  AS CODRESTRICAO_INSERT,

        R.TIPORESTRICAO_0 AS TIPRESTRICAO2_INSERT,
        R.CODRESTRICAO_0  AS CODRESTRICAO2_INSERT,

        R.MODBCICMS_1    AS MODBCICMS,
        R.ALIQICMS_1     AS ALIQICMS,
        R.PERREDBCICMS_1 AS PERREDBCICMS,
        R.MVA_1           AS MVA,
        R.MODBCICMSST_1   AS MODBCICMSST,
        R.PERREDBCST_1    AS PERREDBCST,
        R.PERCDIF_1       AS PERCDIF,
        R.MOTDESICMS_1    AS MOTDESICMS,

        R.DATA_FONTE_1      AS DATA_FONTE,
        R.SEQUENCIA_FONTE_1 AS SEQUENCIA_FONTE,
        R.CHAVE_FONTE_1     AS CHAVE_FONTE,
        R.ROWID_FONTE_1     AS ROWID_FONTE

    FROM VerificaTGFICM R

    WHERE R.POSSUI_INDFINAL_0 = 1
      AND R.POSSUI_INDFINAL_1 = 1

      AND NVL(R.CST_INDFINAL_0, -999)
          <> NVL(R.CST_INDFINAL_1, -999)

      AND R.TIPORESTRICAO_0 IS NOT NULL
      AND R.CODRESTRICAO_0 IS NOT NULL
),

RegrasFiltradas AS (
    /*
        Exclui uma linha totalmente vazia quando existir
        outra linha equivalente com parâmetros preenchidos.
    */
    SELECT
        R.*

    FROM RegrasGeradas R

    WHERE NOT (
        R.MODBCICMS    IS NULL
        AND R.ALIQICMS     IS NULL
        AND R.PERREDBCICMS IS NULL
        AND R.MVA           IS NULL
        AND R.MODBCICMSST   IS NULL
        AND R.PERREDBCST    IS NULL
        AND R.PERCDIF       IS NULL
        AND R.MOTDESICMS    IS NULL

        AND EXISTS (
            SELECT 1
            FROM RegrasGeradas X

            WHERE X.UFORIG = R.UFORIG
              AND X.UFDEST = R.UFDEST

              AND NVL(X.CST_A_CRIAR, -999)
                  = NVL(R.CST_A_CRIAR, -999)

              AND NVL(X.TIPRESTRICAO_INSERT, '#')
                  = NVL(R.TIPRESTRICAO_INSERT, '#')

              AND NVL(
                      X.CODRESTRICAO_INSERT,
                      -999999999999999999
                  )
                  = NVL(
                      R.CODRESTRICAO_INSERT,
                      -999999999999999999
                  )

              AND NVL(X.TIPRESTRICAO2_INSERT, '#')
                  = NVL(R.TIPRESTRICAO2_INSERT, '#')

              AND NVL(
                      X.CODRESTRICAO2_INSERT,
                      -999999999999999999
                  )
                  = NVL(
                      R.CODRESTRICAO2_INSERT,
                      -999999999999999999
                  )

              AND (
                     X.MODBCICMS    IS NOT NULL
                  OR X.ALIQICMS     IS NOT NULL
                  OR X.PERREDBCICMS IS NOT NULL
                  OR X.MVA           IS NOT NULL
                  OR X.MODBCICMSST   IS NOT NULL
                  OR X.PERREDBCST    IS NOT NULL
                  OR X.PERCDIF       IS NOT NULL
                  OR X.MOTDESICMS    IS NOT NULL
              )
        )
    )
)

, ImpactoRestricoes AS (
    /*
        Identifica o campo do cadastro do produto
        que receberá o grupo:

        I -> GRUPOICMS
        K -> GRUPOICMS2
        H -> não atualiza grupo no produto
    */
    SELECT
        R.CPFCNPJORIG,
        R.NCM,
        R.CEST_REGRA,
        R.UFORIG,
        R.UFDEST,

        R.CST_A_CRIAR AS CODTRIB,

        R.TIPRESTRICAO_INSERT  AS TIPRESTRICAO,
        R.CODRESTRICAO_INSERT  AS CODRESTRICAO,
        R.TIPRESTRICAO2_INSERT AS TIPRESTRICAO2,
        R.CODRESTRICAO2_INSERT AS CODRESTRICAO2,

        CASE
            WHEN R.TIPRESTRICAO_INSERT = 'I'
              OR R.TIPRESTRICAO2_INSERT = 'I'
                THEN 'GRUPOICMS'

            WHEN R.TIPRESTRICAO_INSERT = 'K'
              OR R.TIPRESTRICAO2_INSERT = 'K'
                THEN 'GRUPOICMS2'
        END AS CAMPO_ATUALIZAR,

        CASE
            WHEN R.TIPRESTRICAO_INSERT = 'I'
                THEN R.CODRESTRICAO_INSERT

            WHEN R.TIPRESTRICAO2_INSERT = 'I'
                THEN R.CODRESTRICAO2_INSERT

            WHEN R.TIPRESTRICAO_INSERT = 'K'
                THEN R.CODRESTRICAO_INSERT

            WHEN R.TIPRESTRICAO2_INSERT = 'K'
                THEN R.CODRESTRICAO2_INSERT
        END AS GRUPOICMS_NOVO,

        R.DATA_FONTE,
        R.SEQUENCIA_FONTE,
        R.CHAVE_FONTE

    FROM RegrasFiltradas R

    WHERE R.TIPRESTRICAO_INSERT IN ('I', 'K')
       OR R.TIPRESTRICAO2_INSERT IN ('I', 'K')
),

ImpactosUnicos AS (
    /*
        Retira somente duplicidades totalmente idênticas.

        Não agrupa UFs, grupos ou NCMs.
    */
    SELECT DISTINCT
        I.CPFCNPJORIG,
        I.NCM,
        I.CEST_REGRA,
        I.UFORIG,
        I.UFDEST,
        I.CODTRIB,

        I.TIPRESTRICAO,
        I.CODRESTRICAO,
        I.TIPRESTRICAO2,
        I.CODRESTRICAO2,

        I.CAMPO_ATUALIZAR,
        I.GRUPOICMS_NOVO,

        I.DATA_FONTE,
        I.SEQUENCIA_FONTE,
        I.CHAVE_FONTE

    FROM ImpactoRestricoes I

    WHERE I.CAMPO_ATUALIZAR IS NOT NULL
      AND I.GRUPOICMS_NOVO IS NOT NULL
),

QuantidadeGrupos AS (
    /*
        Verifica se o mesmo CNPJ e NCM receberam
        mais de um grupo para o mesmo campo.
    */
    SELECT
        I.CPFCNPJORIG,
        I.NCM,
        I.CEST_REGRA,
        I.CAMPO_ATUALIZAR,

        COUNT(
            DISTINCT I.GRUPOICMS_NOVO
        ) AS QTD_GRUPOS

    FROM ImpactosUnicos I

    GROUP BY
        I.CPFCNPJORIG,
        I.NCM,
        I.CEST_REGRA,
        I.CAMPO_ATUALIZAR
)

SELECT
    I.CPFCNPJORIG,
    I.NCM,
    I.CEST_REGRA,
    I.UFORIG,
    I.UFDEST,

    I.CODTRIB,

    I.TIPRESTRICAO,

    TO_CHAR(
        I.CODRESTRICAO,
        'FM99999999999999999990'
    ) AS CODRESTRICAO,

    I.TIPRESTRICAO2,

    TO_CHAR(
        I.CODRESTRICAO2,
        'FM99999999999999999990'
    ) AS CODRESTRICAO2,

    I.CAMPO_ATUALIZAR,

    TO_CHAR(
        I.GRUPOICMS_NOVO,
        'FM99999999999999999990'
    ) AS GRUPOICMS_NOVO,

    I.DATA_FONTE,
    I.SEQUENCIA_FONTE,
    I.CHAVE_FONTE,

    CASE
        WHEN Q.QTD_GRUPOS > 1
            THEN 'REVISAR'
        ELSE 'OK'
    END AS STATUS

FROM ImpactosUnicos I

INNER JOIN QuantidadeGrupos Q
    ON Q.CPFCNPJORIG     = I.CPFCNPJORIG
   AND Q.NCM             = I.NCM
   AND Q.CEST_REGRA      = I.CEST_REGRA
   AND Q.CAMPO_ATUALIZAR = I.CAMPO_ATUALIZAR

ORDER BY
    CASE
        WHEN Q.QTD_GRUPOS > 1 THEN 1
        ELSE 2
    END,
    I.CPFCNPJORIG,
    I.NCM,
    I.CEST_REGRA,
    I.CAMPO_ATUALIZAR,
    I.UFORIG,
    I.UFDEST,
    I.GRUPOICMS_NOVO,
    I.CODTRIB