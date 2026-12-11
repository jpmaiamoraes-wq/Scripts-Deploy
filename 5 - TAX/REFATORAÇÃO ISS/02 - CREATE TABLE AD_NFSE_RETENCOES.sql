CREATE TABLE AD_NFSE_RETENCOES
AS

WITH PARAMETROS AS (
    SELECT
        0.02 AS TOLERANCIA_FECHAMENTO,
        0.05 AS TOLERANCIA_VALOR_XML
    FROM DUAL
),

/* =============================================================
   1. BASE DA NOTA

   A diferença real entre bruto e líquido passa a ser a principal
   referência para descobrir quais impostos foram efetivamente
   retidos.
   ============================================================= */
BASE AS (
    SELECT
        ITE.NUNOTA,
        ITE.SEQUENCIA,
        ROUND(NVL(ITE.VLRTOT, 0), 2) AS VLRTOT,

        NFSE.MODELO_NFSE,
        ROUND(NVL(NFSE.VALOR_LIQUIDO, 0), 2) AS VALOR_LIQUIDO,
        ROUND(NVL(NFSE.BASE_IMPOSTOS, 0), 2) AS BASE_IMPOSTOS,
        ROUND(NVL(NFSE.BASE_IMPOSTOS_FEDERAIS, 0), 2) AS BASE_IMPOSTOS_FEDERAIS,

        NFSE.ISS_RETIDO,

        ROUND(NVL(NFSE.VLR_ISS, 0), 2)    AS VLR_ISS_XML,
        ROUND(NVL(NFSE.VLR_PIS, 0), 2)    AS VLR_PIS_XML,
        ROUND(NVL(NFSE.VLR_COFINS, 0), 2) AS VLR_COFINS_XML,
        ROUND(NVL(NFSE.VLR_CSLL, 0), 2)   AS VLR_CSLL_XML,
        ROUND(NVL(NFSE.VLR_INSS, 0), 2)   AS VLR_INSS_XML,
        ROUND(NVL(NFSE.VLR_IRRF, 0), 2)   AS VLR_IRRF_XML,

        /* Valores teóricos do PCC para o padrão Nacional */
        ROUND(NVL(NFSE.BASE_IMPOSTOS_FEDERAIS, 0) * 0.0065, 2) AS VLR_PIS_CALCULADO,
        ROUND(NVL(NFSE.BASE_IMPOSTOS_FEDERAIS, 0) * 0.0300, 2) AS VLR_COFINS_CALCULADO,
        ROUND(NVL(NFSE.BASE_IMPOSTOS_FEDERAIS, 0) * 0.0100, 2) AS VLR_CSLL_CALCULADO,

        /* Mantido por compatibilidade/auditoria */
        CASE
            WHEN NFSE.MODELO_NFSE = 'NACIONAL'
            THEN ROUND(NVL(NFSE.VLR_CSLL, 0), 2)
            ELSE NULL
        END AS VLR_PCC_INFORMADO,

        ROUND(
            NVL(ITE.VLRTOT, 0)
            - NVL(NFSE.VALOR_LIQUIDO, 0),
            2
        ) AS DIFERENCA_REAL,

        P.TOLERANCIA_FECHAMENTO,
        P.TOLERANCIA_VALOR_XML

    FROM AD_NFSE_TRIBUTOS NFSE

    JOIN TGFITE ITE
        ON ITE.NUNOTA = NFSE.NUNOTA

    CROSS JOIN PARAMETROS P

    WHERE NFSE.MODELO_NFSE <> 'OUTRO'
),

/* =============================================================
   2. DEFINE O VALOR CANDIDATO DE CADA IMPOSTO

   NACIONAL:
   - PIS/COFINS/CSLL são calculados pela base.
   - Se o XML trouxer um valor praticamente igual ao calculado,
     é usado o valor do XML. Isso preserva diferenças legítimas
     de arredondamento de 1 ou poucos centavos.
   - Se a tag estiver zerada, ausente ou trouxer um valor que não
     seja compatível com a alíquota esperada, usa-se o calculado.

   OUTROS MODELOS:
   - Mantém o valor informado no XML.
   ============================================================= */
VALORES_CANDIDATOS AS (
    SELECT
        B.*,

        /* ISS somente pode participar se estiver efetivamente retido */
        CASE
            WHEN B.MODELO_NFSE = 'NACIONAL'
                 AND B.ISS_RETIDO = 2
            THEN B.VLR_ISS_XML

            WHEN B.MODELO_NFSE <> 'NACIONAL'
                 AND B.ISS_RETIDO = 1
            THEN B.VLR_ISS_XML

            ELSE 0
        END AS VLR_ISS,

        CASE
            WHEN B.MODELO_NFSE = 'NACIONAL' THEN
                CASE
                    WHEN B.VLR_PIS_XML > 0
                         AND ABS(B.VLR_PIS_XML - B.VLR_PIS_CALCULADO)
                             <= B.TOLERANCIA_VALOR_XML
                    THEN B.VLR_PIS_XML
                    ELSE B.VLR_PIS_CALCULADO
                END
            ELSE B.VLR_PIS_XML
        END AS VLR_PIS,

        CASE
            WHEN B.MODELO_NFSE = 'NACIONAL' THEN
                CASE
                    WHEN B.VLR_COFINS_XML > 0
                         AND ABS(B.VLR_COFINS_XML - B.VLR_COFINS_CALCULADO)
                             <= B.TOLERANCIA_VALOR_XML
                    THEN B.VLR_COFINS_XML
                    ELSE B.VLR_COFINS_CALCULADO
                END
            ELSE B.VLR_COFINS_XML
        END AS VLR_COFINS,

        CASE
            WHEN B.MODELO_NFSE = 'NACIONAL' THEN
                CASE
                    WHEN B.VLR_CSLL_XML > 0
                         AND ABS(B.VLR_CSLL_XML - B.VLR_CSLL_CALCULADO)
                             <= B.TOLERANCIA_VALOR_XML
                    THEN B.VLR_CSLL_XML
                    ELSE B.VLR_CSLL_CALCULADO
                END
            ELSE B.VLR_CSLL_XML
        END AS VLR_CSLL,

        B.VLR_INSS_XML AS VLR_INSS,
        B.VLR_IRRF_XML AS VLR_IRRF

    FROM BASE B
),

/* =============================================================
   3. GERA TODAS AS 64 COMBINAÇÕES POSSÍVEIS

   1  = ISS
   2  = PIS
   4  = COFINS
   8  = CSLL
   16 = INSS / CP
   32 = IRRF
   ============================================================= */
COMBINACOES AS (
    SELECT
        LEVEL - 1 AS COMBINACAO
    FROM DUAL
    CONNECT BY LEVEL <= 64
),

/* =============================================================
   4. TESTA TODAS AS COMBINAÇÕES CONTRA A DIFERENÇA REAL

   Não existe mais dependência prévia de PCC_MASK ou de vTotalRet.
   ============================================================= */
TESTES AS (
    SELECT
        B.*,
        C.COMBINACAO,

        CASE WHEN BITAND(C.COMBINACAO, 1)  = 1  THEN 1 ELSE 0 END AS TEM_ISS,
        CASE WHEN BITAND(C.COMBINACAO, 2)  = 2  THEN 1 ELSE 0 END AS TEM_PIS,
        CASE WHEN BITAND(C.COMBINACAO, 4)  = 4  THEN 1 ELSE 0 END AS TEM_COFINS,
        CASE WHEN BITAND(C.COMBINACAO, 8)  = 8  THEN 1 ELSE 0 END AS TEM_CSLL,
        CASE WHEN BITAND(C.COMBINACAO, 16) = 16 THEN 1 ELSE 0 END AS TEM_INSS,
        CASE WHEN BITAND(C.COMBINACAO, 32) = 32 THEN 1 ELSE 0 END AS TEM_IRRF,

        ROUND(
              CASE WHEN BITAND(C.COMBINACAO, 1)  = 1  THEN B.VLR_ISS    ELSE 0 END
            + CASE WHEN BITAND(C.COMBINACAO, 2)  = 2  THEN B.VLR_PIS    ELSE 0 END
            + CASE WHEN BITAND(C.COMBINACAO, 4)  = 4  THEN B.VLR_COFINS ELSE 0 END
            + CASE WHEN BITAND(C.COMBINACAO, 8)  = 8  THEN B.VLR_CSLL   ELSE 0 END
            + CASE WHEN BITAND(C.COMBINACAO, 16) = 16 THEN B.VLR_INSS   ELSE 0 END
            + CASE WHEN BITAND(C.COMBINACAO, 32) = 32 THEN B.VLR_IRRF   ELSE 0 END,
            2
        ) AS TOTAL_RETENCOES

    FROM VALORES_CANDIDATOS B
    CROSS JOIN COMBINACOES C

    WHERE
        /* Não permite selecionar imposto cujo valor candidato seja zero. */
        (BITAND(C.COMBINACAO, 1)  = 0 OR B.VLR_ISS    > 0)
    AND (BITAND(C.COMBINACAO, 2)  = 0 OR B.VLR_PIS    > 0)
    AND (BITAND(C.COMBINACAO, 4)  = 0 OR B.VLR_COFINS > 0)
    AND (BITAND(C.COMBINACAO, 8)  = 0 OR B.VLR_CSLL   > 0)
    AND (BITAND(C.COMBINACAO, 16) = 0 OR B.VLR_INSS   > 0)
    AND (BITAND(C.COMBINACAO, 32) = 0 OR B.VLR_IRRF   > 0)
),

/* =============================================================
   5. CALCULA O ERRO DE CADA COMBINAÇÃO
   ============================================================= */
AVALIADAS AS (
    SELECT
        T.*,

        ROUND(
            ABS(T.DIFERENCA_REAL - T.TOTAL_RETENCOES),
            2
        ) AS DIFERENCA_FECHAMENTO,

        T.TEM_ISS
        + T.TEM_PIS
        + T.TEM_COFINS
        + T.TEM_CSLL
        + T.TEM_INSS
        + T.TEM_IRRF AS QTD_IMPOSTOS

    FROM TESTES T
),

/* =============================================================
   6. MANTÉM AS COMBINAÇÕES QUE FECHAM DENTRO DA TOLERÂNCIA

   A tolerância de R$ 0,02 absorve pequenas diferenças de
   arredondamento entre cálculo por alíquota e valor informado.
   ============================================================= */
VALIDAS AS (
    SELECT
        A.*
    FROM AVALIADAS A
    WHERE A.DIFERENCA_FECHAMENTO <= A.TOLERANCIA_FECHAMENTO
),

/* =============================================================
   7. RANQUEIA AS COMBINAÇÕES VÁLIDAS

   Ordem de preferência:
   1º menor diferença matemática;
   2º maior aderência às tags de retenção presentes no XML;
   3º menor quantidade de impostos, para evitar incluir tributos
      desnecessários quando duas combinações forem equivalentes.
   ============================================================= */
RANQUEADAS AS (
    SELECT
        V.*,

        (
              CASE WHEN V.TEM_ISS = 1
                         AND V.VLR_ISS_XML > 0
                   THEN 1 ELSE 0 END
            + CASE WHEN V.TEM_PIS = 1
                         AND V.VLR_PIS_XML > 0
                   THEN 1 ELSE 0 END
            + CASE WHEN V.TEM_COFINS = 1
                         AND V.VLR_COFINS_XML > 0
                   THEN 1 ELSE 0 END
            + CASE WHEN V.TEM_CSLL = 1
                         AND V.VLR_CSLL_XML > 0
                   THEN 1 ELSE 0 END
            + CASE WHEN V.TEM_INSS = 1
                         AND V.VLR_INSS_XML > 0
                   THEN 1 ELSE 0 END
            + CASE WHEN V.TEM_IRRF = 1
                         AND V.VLR_IRRF_XML > 0
                   THEN 1 ELSE 0 END
        ) AS ADERENCIA_XML,

        ROW_NUMBER() OVER (
            PARTITION BY
                V.NUNOTA,
                V.SEQUENCIA
            ORDER BY
                V.DIFERENCA_FECHAMENTO ASC,

                (
                      CASE WHEN V.TEM_ISS = 1
                                 AND V.VLR_ISS_XML > 0
                           THEN 1 ELSE 0 END
                    + CASE WHEN V.TEM_PIS = 1
                                 AND V.VLR_PIS_XML > 0
                           THEN 1 ELSE 0 END
                    + CASE WHEN V.TEM_COFINS = 1
                                 AND V.VLR_COFINS_XML > 0
                           THEN 1 ELSE 0 END
                    + CASE WHEN V.TEM_CSLL = 1
                                 AND V.VLR_CSLL_XML > 0
                           THEN 1 ELSE 0 END
                    + CASE WHEN V.TEM_INSS = 1
                                 AND V.VLR_INSS_XML > 0
                           THEN 1 ELSE 0 END
                    + CASE WHEN V.TEM_IRRF = 1
                                 AND V.VLR_IRRF_XML > 0
                           THEN 1 ELSE 0 END
                ) DESC,

                V.QTD_IMPOSTOS ASC,
                V.COMBINACAO ASC
        ) AS RN

    FROM VALIDAS V
),

/* =============================================================
   8. MELHOR COMBINAÇÃO
   ============================================================= */
RESULTADO AS (
    SELECT
        R.*
    FROM RANQUEADAS R
    WHERE R.RN = 1
)

/* =============================================================
   9. RESULTADO FINAL
   ============================================================= */
SELECT
    B.NUNOTA,
    B.SEQUENCIA,
    B.MODELO_NFSE,

    B.VLRTOT,
    B.VALOR_LIQUIDO,
    B.BASE_IMPOSTOS,
    B.BASE_IMPOSTOS_FEDERAIS,
    B.DIFERENCA_REAL,

    /* Valores escolhidos para utilização posterior na TGFIMN */
    B.VLR_ISS,
    B.VLR_PIS,
    B.VLR_COFINS,
    B.VLR_CSLL,
    B.VLR_INSS,
    B.VLR_IRRF,

    /* Valores originais do XML para auditoria */
    B.VLR_ISS_XML,
    B.VLR_PIS_XML,
    B.VLR_COFINS_XML,
    B.VLR_CSLL_XML,
    B.VLR_INSS_XML,
    B.VLR_IRRF_XML,

    /* Valores teóricos calculados para o Nacional */
    B.VLR_PIS_CALCULADO,
    B.VLR_COFINS_CALCULADO,
    B.VLR_CSLL_CALCULADO,

    /* Mantidos por compatibilidade com consultas existentes */
    B.VLR_PCC_INFORMADO,

    CASE
        WHEN R.NUNOTA IS NOT NULL THEN
              (CASE WHEN R.TEM_PIS    = 1 THEN 2 ELSE 0 END)
            + (CASE WHEN R.TEM_COFINS = 1 THEN 4 ELSE 0 END)
            + (CASE WHEN R.TEM_CSLL   = 1 THEN 8 ELSE 0 END)
        ELSE NULL
    END AS PCC_MASK,

    CASE
        WHEN ABS(B.DIFERENCA_REAL) <= B.TOLERANCIA_FECHAMENTO THEN 1
        WHEN R.NUNOTA IS NOT NULL THEN 1
        ELSE 0
    END AS PCC_IDENTIFICADO,

    NVL(R.TEM_ISS, 0)    AS TEM_ISS,
    NVL(R.TEM_PIS, 0)    AS TEM_PIS,
    NVL(R.TEM_COFINS, 0) AS TEM_COFINS,
    NVL(R.TEM_CSLL, 0)   AS TEM_CSLL,
    NVL(R.TEM_INSS, 0)   AS TEM_INSS,
    NVL(R.TEM_IRRF, 0)   AS TEM_IRRF,

    R.TOTAL_RETENCOES,
    R.DIFERENCA_FECHAMENTO,
    R.ADERENCIA_XML,

    /* =========================================================
       IMPOSTOS IDENTIFICADOS
       ========================================================= */
    CASE
        WHEN ABS(B.DIFERENCA_REAL) <= B.TOLERANCIA_FECHAMENTO
        THEN 'SEM RETENÇÃO'

        WHEN R.NUNOTA IS NULL
        THEN 'DIVERGÊNCIA NÃO IDENTIFICADA'

        ELSE
            RTRIM(
                  CASE WHEN R.TEM_ISS    = 1 THEN 'ISS + '    END
                || CASE WHEN R.TEM_PIS    = 1 THEN 'PIS + '    END
                || CASE WHEN R.TEM_COFINS = 1 THEN 'COFINS + ' END
                || CASE WHEN R.TEM_CSLL   = 1 THEN 'CSLL + '   END
                || CASE WHEN R.TEM_INSS   = 1 THEN 'INSS + '   END
                || CASE WHEN R.TEM_IRRF   = 1 THEN 'IRRF + '   END,
                ' +'
            )
    END AS IMPOSTOS_RETIDOS,

    /* =========================================================
       STATUS FINAL
       ========================================================= */
    CASE
        WHEN ABS(B.DIFERENCA_REAL) <= B.TOLERANCIA_FECHAMENTO
        THEN 'SEM RETENÇÃO'

        WHEN R.NUNOTA IS NOT NULL
        THEN 'RETENÇÃO IDENTIFICADA'

        ELSE 'DIVERGÊNCIA NÃO IDENTIFICADA'
    END AS STATUS_RETENCAO

FROM VALORES_CANDIDATOS B

LEFT JOIN RESULTADO R
    ON R.NUNOTA = B.NUNOTA
   AND R.SEQUENCIA = B.SEQUENCIA;