CREATE TABLE AD_TTKPITI
AS 

WITH BaseDados AS (
    SELECT
        P.*,
        CASE
            WHEN TRIM(TO_CHAR(P.CFOP)) IN (
                '5101', '5102', '5401', '5402', '5403', '5404', '5405', '5409',
                '5651', '5652', '5653', '5654', '5655', '5656'
            ) THEN 'DENTRO_ESTADO'

            WHEN TRIM(TO_CHAR(P.CFOP)) IN (
                '6101', '6102', '6103', '6104', '6105', '6107', '6108',
                '6401', '6402', '6403', '6404', '6405',
                '6651', '6652', '6653', '6654', '6655', '6656'
            ) THEN 'FORA_ESTADO'
            ELSE 'OUTROS_CFOPS'
        END AS CLASSIFICACAO,

        CASE
            WHEN TRIM(TO_CHAR(P.CFOP)) IN (
                '5101', '5102', '5401', '5402', '5403', '5404', '5405', '5409',
                '5651', '5652', '5653', '5654', '5655', '5656'
            ) THEN P.UFORIG

            -- CFOP interestadual: mantém a UF de destino informada.
            WHEN TRIM(TO_CHAR(P.CFOP)) IN (
                '6101', '6102', '6103', '6104', '6105', '6107', '6108',
                '6401', '6402', '6403', '6404', '6405',
                '6651', '6652', '6653', '6654', '6655', '6656'
            ) THEN P.UFDEST
            ELSE P.UFDEST
        END AS UFDEST_REGRA
    FROM TTKPITI P
    INNER JOIN TTKNOTALIG LIG ON LIG.CHAVE = P.CHAVE
),
-- Etapa 1: Agrupamento principal pelas chaves de negócio (sem CEST)
UltimaOperacaoGeral AS (
    SELECT
        B.*,
        ROW_NUMBER() OVER (
            PARTITION BY
                B.CLASSIFICACAO,
                B.CPFCNPJORIG,
                B.UFORIG,
                CASE WHEN B.CLASSIFICACAO = 'FORA_ESTADO' THEN B.UFDEST_REGRA ELSE NULL END,
                B.NCM,
                B.INDFINAL,
                CASE WHEN B.CLASSIFICACAO = 'FORA_ESTADO' THEN B.ORIGEM ELSE NULL END
            ORDER BY
                B.DATA DESC,
                B.SEQUENCIA DESC
        ) AS RN1
    FROM BaseDados B
    WHERE B.CLASSIFICACAO IN ('DENTRO_ESTADO', 'FORA_ESTADO')
),
-- Registros mais recentes do agrupamento geral
MaisRecentes AS (
    SELECT *
    FROM UltimaOperacaoGeral
    WHERE RN1 = 1
),
-- Etapa 2: Para os casos em que o último CST é 10, 30 ou 70, aplicamos a busca por CEST
RegistrosSTComCEST AS (
    SELECT
        B.*,
        ROW_NUMBER() OVER (
            PARTITION BY
                B.CLASSIFICACAO,
                B.CPFCNPJORIG,
                B.UFORIG,
                CASE WHEN B.CLASSIFICACAO = 'FORA_ESTADO' THEN B.UFDEST_REGRA ELSE NULL END,
                B.NCM,
                B.INDFINAL,
                CASE WHEN B.CLASSIFICACAO = 'FORA_ESTADO' THEN B.ORIGEM ELSE NULL END,
                B.CEST
            ORDER BY
                B.DATA DESC,
                B.SEQUENCIA DESC
        ) AS RN2
    FROM BaseDados B
    INNER JOIN MaisRecentes M
       ON M.CLASSIFICACAO = B.CLASSIFICACAO
      AND M.CPFCNPJORIG   = B.CPFCNPJORIG
      AND M.UFORIG        = B.UFORIG
      AND M.NCM           = B.NCM
      AND M.INDFINAL      = B.INDFINAL
      AND (M.CLASSIFICACAO = 'DENTRO_ESTADO' OR (M.UFDEST_REGRA = B.UFDEST_REGRA AND M.ORIGEM = B.ORIGEM))
    WHERE M.CSTCSOSN IN (10, 30, 70)
      AND B.CSTCSOSN IN (10, 30, 70)
),
-- Resultado Unificado da Última Tributação por NCM
UltimaTributacaoNCM AS (
    SELECT M.*
    FROM MaisRecentes M
    WHERE M.CSTCSOSN NOT IN (10, 30, 70)

    UNION ALL

    SELECT S.*
    FROM RegistrosSTComCEST S
    WHERE S.RN2 = 1
),
-- ANÁLISE TGFPEM 1: Classifica o perfil do CFOP e concatena parâmetros fiscais por NCM/CNPJ
PerfilEParametrosPorCNPJ AS (
    SELECT 
        NCM,
        CPFCNPJORIG,
        CLASSIFICACAO,
        MAX(CASE 
            WHEN TRIM(TO_CHAR(CFOP)) IN ('5102', '5403', '5405', '5409', '5654', '5655', '5656', 
                                         '6102', '6104', '6108', '6403', '6405', '6654', '6655', '6656') 
                THEN 'REVENDA'
            WHEN TRIM(TO_CHAR(CFOP)) IN ('5101', '5401', '5402', '5651', '5652', '5653', 
                                         '6101', '6103', '6105', '6107', '6401', '6402', '6651', '6652', '6653') 
                THEN 'FABRICACAO PROPRIA'
            ELSE 'OUTROS'
        END) AS PERFIL_CFOP,
        MAX(
            CASE 
                WHEN CLASSIFICACAO = 'DENTRO_ESTADO' 
                    THEN TO_CHAR(CSTCSOSN) --|| '_' || TO_CHAR(ALIQICMS)
                ELSE TO_CHAR(CSTCSOSN)
            END
        ) AS COMBINACAO_TRIB
    FROM UltimaTributacaoNCM
    GROUP BY 
        NCM, 
        CPFCNPJORIG,
        CLASSIFICACAO
),
-- ANÁLISE TGFPEM 2: Avalia a ocorrência de divergências de CFOP/CST entre CNPJs para o mesmo NCM
AnaliseTGFPEM AS (
    SELECT 
        NCM,
        CLASSIFICACAO,
        COUNT(DISTINCT PERFIL_CFOP)      AS QTD_PERFIS_CFOP,
        COUNT(DISTINCT COMBINACAO_TRIB) AS QTD_TRIBUTACOES
    FROM PerfilEParametrosPorCNPJ
    GROUP BY 
        NCM,
        CLASSIFICACAO
)
-- ETAPA FINAL: Cruzamento linha a linha com a TGFICM e inclusão dos dois status
SELECT
    AD.CHAVE,
    AD.SEQUENCIA,
    AD.CPFCNPJORIG,
    AD.DATA,
    AD.NCM,
    AD.UFORIG,
    AD.UFDEST,
    AD.UFDEST_REGRA,
    AD.CSTCSOSN,
    AD.MODBCICMS,
    AD.INDFINAL,
    AD.ALIQICMS,
    AD.PERREDBCICMS,
    AD.MVA,
    AD.MODBCICMSST,
    AD.PERREDBCST,
    AD.PERCDIF,
    AD.ORIGEM,
    AD.CFOP,
    AD.CEST,
    AD.MOTDESICMS,
    AD.CLASSIFICACAO,
    
    -- Projeta a alíquota esperada da TGFICM
    CASE 
        WHEN AD.UFORIG <> AD.UFDEST_REGRA 
             AND TRIM(TO_CHAR(AD.ORIGEM)) IN ('1', '2', '3', '8') 
            THEN ICM.ALIQESTRANGEIRA
        ELSE ICM.ALIQUOTA
    END AS ALIQ_TGFICM,
    
    ICM.TIPRESTRICAO,
    
    -- Status da Regra aplicado individualmente em cada linha
    CASE 
        -- 1. Regras de POSSÍVEL ERRO (Inconsistência cadastral no próprio registro)
        WHEN (TO_NUMBER(AD.CSTCSOSN) = 0 AND AD.ALIQICMS = 0)
          OR (TO_NUMBER(AD.CSTCSOSN) = 0 AND AD.UFORIG = AD.UFDEST_REGRA AND AD.ALIQICMS = 4)
          OR (TO_NUMBER(AD.CSTCSOSN) = 0 AND AD.UFORIG <> AD.UFDEST_REGRA AND AD.ALIQICMS = 4) -- INCLUSÃO DIA 13/08/26
            THEN 'POSSIVEL ERRO'

        -- 2. Regra não cadastrada na TGFICM
        WHEN ICM.ROWID IS NULL 
            THEN 'CST / REGRA NÃO EXISTE NA TGFICM'
            
        -- 3. Alíquota Divergente em relação ao cadastro da TGFICM
        WHEN AD.ALIQICMS <> (
            CASE 
                WHEN AD.UFORIG <> AD.UFDEST_REGRA 
                     AND TRIM(TO_CHAR(AD.ORIGEM)) IN ('1', '2', '3', '8') 
                    THEN ICM.ALIQESTRANGEIRA
                ELSE ICM.ALIQUOTA
            END
        ) 
            THEN 'ALIQUOTA DIVERGENTE'
            
        -- 4. Registro perfeitamente alinhado com a TGFICM
        ELSE 'OK'
    END AS STATUS_REGRA,

    -- Nova coluna de STATUS_TGFPEM integrada
    CASE 
        WHEN PEM.QTD_PERFIS_CFOP > 1 AND PEM.QTD_TRIBUTACOES > 1 
            THEN 'TGFEM_CFOP_CST'
            
        WHEN PEM.QTD_PERFIS_CFOP > 1 AND PEM.QTD_TRIBUTACOES = 1 
            THEN 'TGFPEM_CFOP'
            
        WHEN PEM.QTD_PERFIS_CFOP = 1 AND PEM.QTD_TRIBUTACOES > 1 
            THEN 'TGFPEM_CST'
            
        ELSE 'OK'
    END AS STATUS_TGFPEM

FROM UltimaTributacaoNCM AD


-- Join com a análise de TGFPEM por NCM
LEFT JOIN AnaliseTGFPEM PEM 
   ON PEM.NCM           = AD.NCM
  AND PEM.CLASSIFICACAO = AD.CLASSIFICACAO

-- Busca ID da UF de Origem
INNER JOIN TSIUFS UFS_ORI 
   ON UFS_ORI.UF = AD.UFORIG

-- Busca ID da UF de Destino
INNER JOIN TSIUFS UFS_DES 
   ON UFS_DES.UF = AD.UFDEST_REGRA

-- LEFT JOIN para trazer as regras correspondentes da TGFICM
LEFT JOIN TGFICM ICM 
   ON ICM.UFORIG = UFS_ORI.CODUF
  AND ICM.UFDEST = UFS_DES.CODUF
  AND TO_NUMBER(AD.CSTCSOSN) = TO_NUMBER(NVL(ICM.CODTRIB, ICM.CSOSN))
  AND (
        ICM.TIPRESTRICAO IS NULL 
        OR (AD.UFORIG = AD.UFDEST_REGRA AND TO_NUMBER(AD.CSTCSOSN) = 0)
        OR (
             (AD.UFORIG <> AD.UFDEST_REGRA OR TO_NUMBER(AD.CSTCSOSN) <> 0)
             AND (
                   (AD.INDFINAL = 1 AND ICM.TIPRESTRICAO = 'N') 
                OR (AD.INDFINAL = 0 AND ICM.TIPRESTRICAO = 'S')
                 )
           )
      )

-- Mantém estritamente o filtro original de existência na TGFPRO
WHERE EXISTS (SELECT 1 FROM TGFPRO P WHERE P.NCM = AD.NCM)
ORDER BY 
    STATUS_REGRA,
    STATUS_TGFPEM,
    AD.NCM,
    AD.UFORIG,
    AD.UFDEST_REGRA