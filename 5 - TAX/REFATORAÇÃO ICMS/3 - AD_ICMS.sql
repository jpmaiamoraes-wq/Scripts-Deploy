CREATE TABLE AD_ICMS
AS
WITH RegrasRankeadas AS (
    SELECT
        AD.CPFCNPJORIG,
        AD.CLASSIFICACAO,
        AD.UFORIG,
        AD.UFDEST_REGRA AS UFDEST,
        AD.NCM,

        /* =====================================================
           ORIGEM REAL
           ===================================================== */
        CASE
            WHEN AD.CLASSIFICACAO = 'FORA_ESTADO'
                THEN NVL(TO_CHAR(AD.ORIGEM), 'SEM_ORIGEM')
            ELSE 'DESCONSIDERA_ORIGEM'
        END AS ORIGEM_REGRA,

        /* =====================================================
           TIPO DE ORIGEM

           1,2,3,8 = ESTRANGEIRA
           Demais = NACIONAL
           ===================================================== */
        CASE
            WHEN AD.CLASSIFICACAO = 'FORA_ESTADO'
             AND TO_CHAR(AD.ORIGEM) IN ('1', '2', '3', '8')
                THEN 'ESTRANGEIRA'

            WHEN AD.CLASSIFICACAO = 'FORA_ESTADO'
                THEN 'NACIONAL'

            ELSE 'DESCONSIDERA_ORIGEM'
        END AS TIPO_ORIGEM,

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
        AD.ALIQICMSFCP,
        AD.ALIQSUBTRIB,

        AD.DATA      AS DATA_FONTE,
        AD.SEQUENCIA AS SEQUENCIA_FONTE,
        AD.CHAVE     AS CHAVE_FONTE,
        ROWIDTOCHAR(AD.ROWID) AS ROWID_FONTE,

        /* =====================================================
           PRIMEIRA PRIORIZAÃ‡ÃƒO

           Ãšltima regra de CADA ORIGEM REAL
           por NCM / UFDEST / INDFINAL
           ===================================================== */
        ROW_NUMBER() OVER (
            PARTITION BY
                AD.CPFCNPJORIG,
                AD.CLASSIFICACAO,
                AD.UFORIG,
                AD.UFDEST_REGRA,
                AD.NCM,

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
    SELECT
        R.*
    FROM RegrasRankeadas R
    WHERE R.RN = 1
),

UltimasRegrasTipoOrigem AS (
    /* =========================================================
       SEGUNDA PRIORIZAÃ‡ÃƒO

       Depois da Ãºltima regra de cada ORIGEM REAL,
       escolhe:

       - Ãºltima NACIONAL
       - Ãºltima ESTRANGEIRA

       para cada NCM / UFDEST / INDFINAL.
       ========================================================= */
    SELECT
        X.*
    FROM (
        SELECT
            R.*,

            ROW_NUMBER() OVER (
                PARTITION BY
                    R.CPFCNPJORIG,
                    R.CLASSIFICACAO,
                    R.UFORIG,
                    R.UFDEST,
                    R.NCM,
                    R.TIPO_ORIGEM,
                    R.INDFINAL

                ORDER BY
                    R.DATA_FONTE DESC NULLS LAST,
                    R.SEQUENCIA_FONTE DESC NULLS LAST,
                    R.CHAVE_FONTE DESC NULLS LAST,
                    R.ROWID_FONTE DESC
            ) AS RN_TIPO_ORIGEM

        FROM UltimasRegras R
    ) X

    WHERE X.RN_TIPO_ORIGEM = 1
),

ResumoRegras AS (
    /* =========================================================
       CONSOLIDA NACIONAL + ESTRANGEIRA

       Caso exista nacional:
           campos normais -> NACIONAL

       Caso NÃƒO exista nacional:
           campos normais -> ESTRANGEIRA
           ALIQICMS       -> AD_ALIQ_ICMS_UF

       ALIQESTRANGEIRA:
           sempre regra estrangeira

       MARGLUCROEST:
           sempre MVA da regra estrangeira
       ========================================================= */
    SELECT
        R.CPFCNPJORIG,
        R.CLASSIFICACAO,
        R.UFORIG,
        R.UFDEST,
        R.NCM,

        /* =====================================================
           EXISTÃŠNCIA DOS INDFINAL
           ===================================================== */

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

        /* =====================================================
           EXISTÃŠNCIA DE ORIGEM NACIONAL
           ===================================================== */

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                 AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                    THEN 1
                ELSE 0
            END
        ) AS POSSUI_NACIONAL_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                 AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                    THEN 1
                ELSE 0
            END
        ) AS POSSUI_NACIONAL_1,


        /* =====================================================
           INDFINAL = 0
           CAMPOS ESTRUTURAIS

           NACIONAL
               â†“
           ESTRANGEIRA
           ===================================================== */

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.CST_COMPARACAO
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.CST_COMPARACAO
                END
            )
        ) AS CST_INDFINAL_0,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.TIPORESTRICAO
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.TIPORESTRICAO
                END
            )
        ) AS TIPORESTRICAO_0,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.CODRESTRICAO
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.CODRESTRICAO
                END
            )
        ) AS CODRESTRICAO_0,


        /* =====================================================
           MODBCICMS
           ===================================================== */

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.MODBCICMS
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.MODBCICMS
                END
            )
        ) AS MODBCICMS_0,


        /* =====================================================
           ALIQICMS

           SE EXISTE NACIONAL:
               usa ALIQICMS da nacional

           SE NÃƒO EXISTE NACIONAL:
               usa alÃ­quota padrÃ£o UFORIG x UFDEST
           ===================================================== */

        CASE
            /*
               CST/CSOSN sem destaque de alÃ­quota prÃ³pria.
               A exceÃ§Ã£o tem prioridade sobre a alÃ­quota padrÃ£o
               interestadual da AD_ALIQ_ICMS_UF.
            */
            WHEN COALESCE(
                MAX(
                    CASE
                        WHEN R.INDFINAL = 0
                         AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                            THEN R.CST_COMPARACAO
                    END
                ),
                MAX(
                    CASE
                        WHEN R.INDFINAL = 0
                         AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                            THEN R.CST_COMPARACAO
                    END
                )
            ) IN (40, 41, 60)
            THEN 0

            WHEN MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN 1
                    ELSE 0
                END
            ) = 1
            THEN
                MAX(
                    CASE
                        WHEN R.INDFINAL = 0
                         AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                            THEN R.ALIQICMS
                    END
                )

            ELSE
                MAX(AP.ALIQICMS)
        END AS ALIQICMS_0,


        /* =====================================================
           DEMAIS CAMPOS NORMAIS

           Nacional primeiro.
           Estrangeira como fallback.
           ===================================================== */
        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.ALIQICMSFCP
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.ALIQICMSFCP
                END
            )
        ) AS ALIQICMSFCP_0,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.ALIQSUBTRIB
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.ALIQSUBTRIB
                END
            )
        ) AS ALIQSUBTRIB_0,



        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.PERREDBCICMS
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.PERREDBCICMS
                END
            )
        ) AS PERREDBCICMS_0,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.MVA
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.MVA
                END
            )
        ) AS MVA_0,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.MODBCICMSST
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.MODBCICMSST
                END
            )
        ) AS MODBCICMSST_0,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.PERREDBCST
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.PERREDBCST
                END
            )
        ) AS PERREDBCST_0,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.PERCDIF
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.PERCDIF
                END
            )
        ) AS PERCDIF_0,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.MOTDESICMS
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.MOTDESICMS
                END
            )
        ) AS MOTDESICMS_0,


        /* =====================================================
           CAMPOS ESPECÃFICOS DA ORIGEM ESTRANGEIRA
           ===================================================== */

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                 AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                    THEN R.ALIQICMS
            END
        ) AS ALIQESTRANGEIRA_0,

        MAX(
            CASE
                WHEN R.INDFINAL = 0
                 AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                    THEN R.MVA
            END
        ) AS MARGLUCROEST_0,


        /* =====================================================
           FONTE INDFINAL 0
           ===================================================== */

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.DATA_FONTE
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.DATA_FONTE
                END
            )
        ) AS DATA_FONTE_0,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.SEQUENCIA_FONTE
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.SEQUENCIA_FONTE
                END
            )
        ) AS SEQUENCIA_FONTE_0,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.CHAVE_FONTE
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.CHAVE_FONTE
                END
            )
        ) AS CHAVE_FONTE_0,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.ROWID_FONTE
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 0
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.ROWID_FONTE
                END
            )
        ) AS ROWID_FONTE_0,


        /* =====================================================
           INDFINAL = 1
           CAMPOS ESTRUTURAIS
           ===================================================== */

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.CST_COMPARACAO
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.CST_COMPARACAO
                END
            )
        ) AS CST_INDFINAL_1,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.TIPORESTRICAO
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.TIPORESTRICAO
                END
            )
        ) AS TIPORESTRICAO_1,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.CODRESTRICAO
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.CODRESTRICAO
                END
            )
        ) AS CODRESTRICAO_1,


        /* =====================================================
           MODBCICMS
           ===================================================== */

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.MODBCICMS
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.MODBCICMS
                END
            )
        ) AS MODBCICMS_1,


        /* =====================================================
           ALIQICMS - INDFINAL 1
           ===================================================== */

        CASE
            /*
               CST/CSOSN sem destaque de alÃ­quota prÃ³pria.
               A exceÃ§Ã£o tem prioridade sobre a alÃ­quota padrÃ£o
               interestadual da AD_ALIQ_ICMS_UF.
            */
            WHEN COALESCE(
                MAX(
                    CASE
                        WHEN R.INDFINAL = 1
                         AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                            THEN R.CST_COMPARACAO
                    END
                ),
                MAX(
                    CASE
                        WHEN R.INDFINAL = 1
                         AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                            THEN R.CST_COMPARACAO
                    END
                )
            ) IN (40, 41, 60)
            THEN 0

            WHEN MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN 1
                    ELSE 0
                END
            ) = 1
            THEN
                MAX(
                    CASE
                        WHEN R.INDFINAL = 1
                         AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                            THEN R.ALIQICMS
                    END
                )

            ELSE
                MAX(AP.ALIQICMS)
        END AS ALIQICMS_1,


        /* =====================================================
           DEMAIS CAMPOS NORMAIS - INDFINAL 1
           ===================================================== */
        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.ALIQICMSFCP
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.ALIQICMSFCP
                END
            )
        ) AS ALIQICMSFCP_1,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.ALIQSUBTRIB
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.ALIQSUBTRIB
                END
            )
        ) AS ALIQSUBTRIB_1,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.PERREDBCICMS
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.PERREDBCICMS
                END
            )
        ) AS PERREDBCICMS_1,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.MVA
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.MVA
                END
            )
        ) AS MVA_1,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.MODBCICMSST
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.MODBCICMSST
                END
            )
        ) AS MODBCICMSST_1,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.PERREDBCST
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.PERREDBCST
                END
            )
        ) AS PERREDBCST_1,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.PERCDIF
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.PERCDIF
                END
            )
        ) AS PERCDIF_1,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.MOTDESICMS
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.MOTDESICMS
                END
            )
        ) AS MOTDESICMS_1,


        /* =====================================================
           ESTRANGEIRO - INDFINAL 1
           ===================================================== */

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                 AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                    THEN R.ALIQICMS
            END
        ) AS ALIQESTRANGEIRA_1,

        MAX(
            CASE
                WHEN R.INDFINAL = 1
                 AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                    THEN R.MVA
            END
        ) AS MARGLUCROEST_1,


        /* =====================================================
           FONTE INDFINAL 1
           ===================================================== */

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.DATA_FONTE
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.DATA_FONTE
                END
            )
        ) AS DATA_FONTE_1,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.SEQUENCIA_FONTE
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.SEQUENCIA_FONTE
                END
            )
        ) AS SEQUENCIA_FONTE_1,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.CHAVE_FONTE
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.CHAVE_FONTE
                END
            )
        ) AS CHAVE_FONTE_1,

        COALESCE(
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM <> 'ESTRANGEIRA'
                        THEN R.ROWID_FONTE
                END
            ),
            MAX(
                CASE
                    WHEN R.INDFINAL = 1
                     AND R.TIPO_ORIGEM = 'ESTRANGEIRA'
                        THEN R.ROWID_FONTE
                END
            )
        ) AS ROWID_FONTE_1

    FROM UltimasRegrasTipoOrigem R

    /* =========================================================
       TABELA DAS ALÃQUOTAS PADRÃƒO

       Uma linha por:
       UFORIG + UFDEST
       ========================================================= */
    LEFT JOIN AD_ALIQ_ICMS_UF AP
        ON AP.UFORIG = R.UFORIG
       AND AP.UFDEST = R.UFDEST

    GROUP BY
        R.CPFCNPJORIG,
        R.CLASSIFICACAO,
        R.UFORIG,
        R.UFDEST,
        R.NCM
),

VerificaTGFICM AS (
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
                              NVL(
                                  ICM.CODTRIB,
                                  ICM.CSOSN
                              )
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

    /* =========================================================
       1. SOMENTE INDFINAL 0
       ========================================================= */

    SELECT
        R.CPFCNPJORIG,
        R.CLASSIFICACAO,
        R.NCM,
        R.UFORIG,
        R.UFDEST,

        R.CST_INDFINAL_0 AS CST_A_CRIAR,

        R.TIPORESTRICAO_0 AS TIPRESTRICAO_INSERT,
        R.CODRESTRICAO_0  AS CODRESTRICAO_INSERT,

        'S' AS TIPRESTRICAO2_INSERT,
        -1  AS CODRESTRICAO2_INSERT,

        R.MODBCICMS_0       AS MODBCICMS,
        R.ALIQICMS_0        AS ALIQICMS,
        R.ALIQICMSFCP_0     AS ALIQICMSFCP,
        R.ALIQSUBTRIB_0     AS ALIQSUBTRIB,
        R.PERREDBCICMS_0    AS PERREDBCICMS,
        R.MVA_0             AS MVA,

        R.ALIQESTRANGEIRA_0 AS ALIQESTRANGEIRA,
        R.MARGLUCROEST_0    AS MARGLUCROEST,

        R.MODBCICMSST_0     AS MODBCICMSST,
        R.PERREDBCST_0      AS PERREDBCST,
        R.PERCDIF_0         AS PERCDIF,
        R.MOTDESICMS_0      AS MOTDESICMS,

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


    /* =========================================================
       2. SOMENTE INDFINAL 1
       ========================================================= */

    SELECT
        R.CPFCNPJORIG,
        R.CLASSIFICACAO,
        R.NCM,
        R.UFORIG,
        R.UFDEST,

        R.CST_INDFINAL_1 AS CST_A_CRIAR,

        R.TIPORESTRICAO_1 AS TIPRESTRICAO_INSERT,
        R.CODRESTRICAO_1  AS CODRESTRICAO_INSERT,

        'S' AS TIPRESTRICAO2_INSERT,
        -1  AS CODRESTRICAO2_INSERT,

        R.MODBCICMS_1       AS MODBCICMS,
        R.ALIQICMS_1        AS ALIQICMS,
        R.ALIQICMSFCP_1     AS ALIQICMSFCP,
        R.ALIQSUBTRIB_1     AS ALIQSUBTRIB,
        R.PERREDBCICMS_1    AS PERREDBCICMS,
        R.MVA_1             AS MVA,

        R.ALIQESTRANGEIRA_1 AS ALIQESTRANGEIRA,
        R.MARGLUCROEST_1    AS MARGLUCROEST,

        R.MODBCICMSST_1     AS MODBCICMSST,
        R.PERREDBCST_1      AS PERREDBCST,
        R.PERCDIF_1         AS PERCDIF,
        R.MOTDESICMS_1      AS MOTDESICMS,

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


    /* =========================================================
       3. POSSUI INDFINAL 0 E 1

       REGRA GERAL PELO INDFINAL 0
       ========================================================= */

    SELECT
        R.CPFCNPJORIG,
        R.CLASSIFICACAO,
        R.NCM,
        R.UFORIG,
        R.UFDEST,

        R.CST_INDFINAL_0 AS CST_A_CRIAR,

        R.TIPORESTRICAO_0 AS TIPRESTRICAO_INSERT,
        R.CODRESTRICAO_0  AS CODRESTRICAO_INSERT,

        'S' AS TIPRESTRICAO2_INSERT,
        -1  AS CODRESTRICAO2_INSERT,

        R.MODBCICMS_0       AS MODBCICMS,
        R.ALIQICMS_0        AS ALIQICMS,
        R.ALIQICMSFCP_0     AS ALIQICMSFCP,
        R.ALIQSUBTRIB_0     AS ALIQSUBTRIB,
        R.PERREDBCICMS_0    AS PERREDBCICMS,
        R.MVA_0             AS MVA,

        R.ALIQESTRANGEIRA_0 AS ALIQESTRANGEIRA,
        R.MARGLUCROEST_0    AS MARGLUCROEST,

        R.MODBCICMSST_0     AS MODBCICMSST,
        R.PERREDBCST_0      AS PERREDBCST,
        R.PERCDIF_0         AS PERCDIF,
        R.MOTDESICMS_0      AS MOTDESICMS,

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


    /* =========================================================
       4. INDFINAL 0 E 1 COM CST DIFERENTE

       A regra específica de consumidor final usa sempre
       o grupo principal do INDFINAL 0.
       ========================================================= */

    SELECT
        R.CPFCNPJORIG,
        R.CLASSIFICACAO,
        R.NCM,
        R.UFORIG,
        R.UFDEST,

        R.CST_INDFINAL_1 AS CST_A_CRIAR,

        'N' AS TIPRESTRICAO_INSERT,
        -1  AS CODRESTRICAO_INSERT,

        R.TIPORESTRICAO_0 AS TIPRESTRICAO2_INSERT,
        R.CODRESTRICAO_0  AS CODRESTRICAO2_INSERT,

        R.MODBCICMS_1       AS MODBCICMS,
        R.ALIQICMS_1        AS ALIQICMS,
        R.ALIQICMSFCP_1     AS ALIQICMSFCP,
        R.ALIQSUBTRIB_1     AS ALIQSUBTRIB,
        R.PERREDBCICMS_1    AS PERREDBCICMS,
        R.MVA_1             AS MVA,

        R.ALIQESTRANGEIRA_1 AS ALIQESTRANGEIRA,
        R.MARGLUCROEST_1    AS MARGLUCROEST,

        R.MODBCICMSST_1     AS MODBCICMSST,
        R.PERREDBCST_1      AS PERREDBCST,
        R.PERCDIF_1         AS PERCDIF,
        R.MOTDESICMS_1      AS MOTDESICMS,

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
    /* =========================================================
       Remove linha totalmente vazia quando existir outra
       regra equivalente com parÃ¢metros preenchidos.
       ========================================================= */

    SELECT
        R.*

    FROM RegrasGeradas R

    WHERE NOT (
        R.MODBCICMS       IS NULL
        AND R.ALIQICMS        IS NULL
        AND R.ALIQICMSFCP IS NULL
        AND R.ALIQSUBTRIB IS NULL
        AND R.PERREDBCICMS    IS NULL
        AND R.MVA              IS NULL
        AND R.ALIQESTRANGEIRA IS NULL
        AND R.MARGLUCROEST    IS NULL
        AND R.MODBCICMSST      IS NULL
        AND R.PERREDBCST       IS NULL
        AND R.PERCDIF          IS NULL
        AND R.MOTDESICMS       IS NULL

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
                  =
                  NVL(
                      R.CODRESTRICAO_INSERT,
                      -999999999999999999
                  )

              AND NVL(X.TIPRESTRICAO2_INSERT, '#')
                  = NVL(R.TIPRESTRICAO2_INSERT, '#')

              AND NVL(
                      X.CODRESTRICAO2_INSERT,
                      -999999999999999999
                  )
                  =
                  NVL(
                      R.CODRESTRICAO2_INSERT,
                      -999999999999999999
                  )

              AND (
                     X.MODBCICMS       IS NOT NULL
                  OR X.ALIQICMS        IS NOT NULL
                  OR X.ALIQICMSFCP     IS NOT NULL
                  OR X.ALIQSUBTRIB     IS NOT NULL
                  OR X.PERREDBCICMS    IS NOT NULL
                  OR X.MVA              IS NOT NULL
                  OR X.ALIQESTRANGEIRA IS NOT NULL
                  OR X.MARGLUCROEST    IS NOT NULL
                  OR X.MODBCICMSST      IS NOT NULL
                  OR X.PERREDBCST       IS NOT NULL
                  OR X.PERCDIF          IS NOT NULL
                  OR X.MOTDESICMS       IS NOT NULL
              )
        )
    )
),

RegrasPriorizadas AS (
    /* =========================================================
       DEDUPLICAÃ‡ÃƒO FINAL

       MantÃ©m a lÃ³gica original:
       nÃ£o inclui NCM na chave final da TGFICM.
       ========================================================= */

    SELECT
        R.*,

        ROW_NUMBER() OVER (
            PARTITION BY
                R.UFORIG,
                R.UFDEST,
                R.TIPRESTRICAO_INSERT,
                R.CODRESTRICAO_INSERT,
                R.TIPRESTRICAO2_INSERT,
                R.CODRESTRICAO2_INSERT

            ORDER BY
                R.DATA_FONTE DESC NULLS LAST,
                R.SEQUENCIA_FONTE DESC NULLS LAST,
                R.CHAVE_FONTE DESC NULLS LAST,
                R.ROWID_FONTE DESC
        ) AS RN_REGRA_FINAL

    FROM RegrasFiltradas R
),

RegrasSemDuplicidade AS (
    SELECT
        R.UFORIG,
        R.UFDEST,

        R.TIPRESTRICAO_INSERT,
        R.CODRESTRICAO_INSERT,

        R.TIPRESTRICAO2_INSERT,
        R.CODRESTRICAO2_INSERT,

        R.CST_A_CRIAR,

        R.MODBCICMS,
        R.ALIQICMS,
        R.ALIQICMSFCP,
        R.ALIQSUBTRIB,
        R.PERREDBCICMS,
        R.MVA,

        R.ALIQESTRANGEIRA,
        R.MARGLUCROEST,

        R.MODBCICMSST,
        R.PERREDBCST,
        R.PERCDIF,
        R.MOTDESICMS

    FROM RegrasPriorizadas R

    WHERE R.RN_REGRA_FINAL = 1
)

SELECT
    UFORIG,
    UFDEST,

    TIPRESTRICAO_INSERT AS TIPRESTRICAO,

    TO_CHAR(
        CODRESTRICAO_INSERT,
        'FM99999999999999999990'
    ) AS CODRESTRICAO,

    TIPRESTRICAO2_INSERT AS TIPRESTRICAO2,

    TO_CHAR(
        CODRESTRICAO2_INSERT,
        'FM99999999999999999990'
    ) AS CODRESTRICAO2,

    CST_A_CRIAR AS CODTRIB,

    MODBCICMS,
    ALIQICMS,
    ALIQICMSFCP,
    ALIQSUBTRIB,
    PERREDBCICMS,
    MVA,

    ALIQESTRANGEIRA,
    MARGLUCROEST,

    MODBCICMSST,
    PERREDBCST,
    PERCDIF,
    MOTDESICMS

FROM RegrasSemDuplicidade

ORDER BY
    UFORIG,
    UFDEST,
    TIPRESTRICAO,
    CODRESTRICAO,
    TIPRESTRICAO2,
    CODRESTRICAO2