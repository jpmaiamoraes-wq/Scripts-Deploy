INSERT INTO TGFIMN
(
    NUNOTA,
    SEQUENCIA,
    CODIMP,
    TIPIMP,
    BASE,
    ALIQUOTA,
    VALOR
)

WITH IMPOSTOS_ESPERADOS AS (

    /* =========================================================
       PIS - CODIMP 2
       ========================================================= */
    SELECT
        R.NUNOTA,
        R.SEQUENCIA,
        2 AS CODIMP,

        R.BASE_IMPOSTOS AS BASE,

        CASE
            WHEN NVL(R.BASE_IMPOSTOS, 0) <> 0
            THEN ROUND((R.VLR_PIS / R.BASE_IMPOSTOS)*100,2)
            ELSE 0
        END AS ALIQUOTA,

        R.VLR_PIS AS VALOR

    FROM AD_NFSE_RETENCOES R

    WHERE R.STATUS_RETENCAO IN ('RETENÇÃO IDENTIFICADA','RETENÇÃO IDENTIFICADA - DIVERGÊNCIA PCC')
      AND R.TEM_PIS = 1
      AND NVL(R.VLR_PIS, 0) <> 0


    UNION ALL


    /* =========================================================
       COFINS - CODIMP 3
       ========================================================= */
    SELECT
        R.NUNOTA,
        R.SEQUENCIA,
        3 AS CODIMP,

        R.BASE_IMPOSTOS AS BASE,

        CASE
            WHEN NVL(R.BASE_IMPOSTOS, 0) <> 0
            THEN ROUND((R.VLR_COFINS / R.BASE_IMPOSTOS)*100,2)
            ELSE 0
        END AS ALIQUOTA,

        R.VLR_COFINS AS VALOR

    FROM AD_NFSE_RETENCOES R

    WHERE R.STATUS_RETENCAO IN ('RETENÇÃO IDENTIFICADA','RETENÇÃO IDENTIFICADA - DIVERGÊNCIA PCC')
      AND R.TEM_COFINS = 1
      AND NVL(R.VLR_COFINS, 0) <> 0


    UNION ALL


    /* =========================================================
       CSLL - CODIMP 4
       ========================================================= */
    SELECT
        R.NUNOTA,
        R.SEQUENCIA,
        4 AS CODIMP,

        R.BASE_IMPOSTOS AS BASE,

        CASE
            WHEN NVL(R.BASE_IMPOSTOS, 0) <> 0
            THEN ROUND((R.VLR_CSLL / R.BASE_IMPOSTOS)*100,2)
            ELSE 0
        END AS ALIQUOTA,

        R.VLR_CSLL AS VALOR

    FROM AD_NFSE_RETENCOES R

    WHERE R.STATUS_RETENCAO IN ('RETENÇÃO IDENTIFICADA','RETENÇÃO IDENTIFICADA - DIVERGÊNCIA PCC')
      AND R.TEM_CSLL = 1
      AND NVL(R.VLR_CSLL, 0) <> 0


    UNION ALL


    /* =========================================================
       INSS - CODIMP 6
       ========================================================= */
    SELECT
        R.NUNOTA,
        R.SEQUENCIA,
        6 AS CODIMP,

        R.BASE_IMPOSTOS AS BASE,

        CASE
            WHEN NVL(R.BASE_IMPOSTOS, 0) <> 0
            THEN ROUND((R.VLR_INSS / R.BASE_IMPOSTOS)*100,2)
            ELSE 0
        END AS ALIQUOTA,

        R.VLR_INSS AS VALOR

    FROM AD_NFSE_RETENCOES R

    WHERE R.STATUS_RETENCAO IN ('RETENÇÃO IDENTIFICADA','RETENÇÃO IDENTIFICADA - DIVERGÊNCIA PCC')
      AND R.TEM_INSS = 1
      AND NVL(R.VLR_INSS, 0) <> 0


    UNION ALL


    /* =========================================================
       IRRF - CODIMP 7
       ========================================================= */
    SELECT
        R.NUNOTA,
        R.SEQUENCIA,
        7 AS CODIMP,

        R.BASE_IMPOSTOS AS BASE,

        CASE
            WHEN NVL(R.BASE_IMPOSTOS, 0) <> 0
            THEN ROUND((R.VLR_IRRF / R.BASE_IMPOSTOS)*100,2)
            ELSE 0
        END AS ALIQUOTA,

        R.VLR_IRRF AS VALOR

    FROM AD_NFSE_RETENCOES R

    WHERE R.STATUS_RETENCAO IN ('RETENÇÃO IDENTIFICADA','RETENÇÃO IDENTIFICADA - DIVERGÊNCIA PCC')
      AND R.TEM_IRRF = 1
      AND NVL(R.VLR_IRRF, 0) <> 0
)

SELECT
    E.NUNOTA,
    E.SEQUENCIA,
    E.CODIMP,
    -1 AS TIPIMP,
    E.BASE,
    E.ALIQUOTA,
    E.VALOR

FROM IMPOSTOS_ESPERADOS E

WHERE NOT EXISTS (
    SELECT 1
    FROM TGFIMN IMN
    WHERE IMN.NUNOTA = E.NUNOTA
      AND IMN.SEQUENCIA = E.SEQUENCIA
      AND IMN.CODIMP = E.CODIMP
);