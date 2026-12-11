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

            WHEN TRIM(TO_CHAR(P.CFOP)) IN (
                '6101', '6102', '6103', '6104', '6105', '6107', '6108',
                '6401', '6402', '6403', '6404', '6405',
                '6651', '6652', '6653', '6654', '6655', '6656'
            ) THEN P.UFDEST

            ELSE P.UFDEST
        END AS UFDEST_REGRA

    FROM TTKPITI P
    WHERE EXISTS (SELECT 1 FROM TTKNOTALIG LIG WHERE LIG.CHAVE = P.CHAVE)
),

/* =========================================================
   ÚLTIMA OPERAÇÃO POR CONTEXTO FISCAL
   ========================================================= */
UltimaOperacaoGeral AS (
    SELECT
        B.*,
        ROW_NUMBER() OVER (
            PARTITION BY
                B.CLASSIFICACAO,
                B.CPFCNPJORIG,
                B.UFORIG,
                CASE
                    WHEN B.CLASSIFICACAO = 'FORA_ESTADO'
                    THEN B.UFDEST_REGRA
                    ELSE NULL
                END,
                B.NCM,
                B.INDFINAL,
                CASE
                    WHEN B.CLASSIFICACAO = 'FORA_ESTADO'
                    THEN B.ORIGEM
                    ELSE NULL
                END
            ORDER BY
                B.DATA DESC,
                B.SEQUENCIA DESC,
                B.CHAVE DESC
        ) AS RN1
    FROM BaseDados B
    WHERE B.CLASSIFICACAO IN ('DENTRO_ESTADO', 'FORA_ESTADO')
),

MaisRecentes AS (
    SELECT *
    FROM UltimaOperacaoGeral
    WHERE RN1 = 1
),

/* =========================================================
   CST 10 / 30 / 70: PRESERVA CEST
   ========================================================= */
RegistrosSTComCEST AS (
    SELECT
        B.*,
        ROW_NUMBER() OVER (
            PARTITION BY
                B.CLASSIFICACAO,
                B.CPFCNPJORIG,
                B.UFORIG,
                CASE
                    WHEN B.CLASSIFICACAO = 'FORA_ESTADO'
                    THEN B.UFDEST_REGRA
                    ELSE NULL
                END,
                B.NCM,
                B.INDFINAL,
                CASE
                    WHEN B.CLASSIFICACAO = 'FORA_ESTADO'
                    THEN B.ORIGEM
                    ELSE NULL
                END,
                B.CEST
            ORDER BY
                B.DATA DESC,
                B.SEQUENCIA DESC,
                B.CHAVE DESC
        ) AS RN2

    FROM BaseDados B
    INNER JOIN MaisRecentes M
       ON M.CLASSIFICACAO = B.CLASSIFICACAO
      AND M.CPFCNPJORIG   = B.CPFCNPJORIG
      AND M.UFORIG        = B.UFORIG
      AND M.NCM           = B.NCM
      AND M.INDFINAL      = B.INDFINAL
      AND (
            M.CLASSIFICACAO = 'DENTRO_ESTADO'
            OR (
                M.UFDEST_REGRA = B.UFDEST_REGRA
                AND NVL(TRIM(TO_CHAR(M.ORIGEM)), '#') = NVL(TRIM(TO_CHAR(B.ORIGEM)), '#')
            )
          )
    WHERE M.CSTCSOSN IN (10, 30, 70)
      AND B.CSTCSOSN IN (10, 30, 70)
),

UltimaTributacaoNCM AS (
    SELECT M.*
    FROM MaisRecentes M
    WHERE M.CSTCSOSN NOT IN (10, 30, 70)

    UNION ALL

    SELECT S.*
    FROM RegistrosSTComCEST S
    WHERE S.RN2 = 1
),

/* =========================================================
   PERFIL / ASSINATURA TRIBUTÁRIA POR CNPJ E POR REGRA

   IMPORTANTE:
   Não agregamos mais todos os estados de FORA_ESTADO em uma
   única linha. Cada UFDEST_REGRA permanece independente.

   Também preservamos INDFINAL, ORIGEM e CEST quando eles
   fazem parte da regra fiscal, para não comparar cenários
   diferentes entre si.
   ========================================================= */
PerfilEParametrosPorCNPJ AS (
    SELECT DISTINCT
        U.NCM,
        U.CPFCNPJORIG,
        U.CLASSIFICACAO,

        /* Dentro do estado = UFORIG; fora = UFDEST_REGRA */
        U.UFDEST_REGRA AS UF_ANALISE,

        U.INDFINAL,

        CASE
            WHEN U.CLASSIFICACAO = 'FORA_ESTADO'
            THEN NVL(TRIM(TO_CHAR(U.ORIGEM)), 'SEM_ORIGEM')
            ELSE 'DESCONSIDERA_ORIGEM'
        END AS ORIGEM_REGRA,

        CASE
            WHEN U.CSTCSOSN IN (10, 30, 70)
            THEN NVL(TRIM(TO_CHAR(U.CEST)), 'SEM_CEST')
            ELSE 'DESCONSIDERA_CEST'
        END AS CEST_REGRA,

        CASE
            WHEN TRIM(TO_CHAR(U.CFOP)) IN (
                '5102', '5403', '5405', '5409',
                '5654', '5655', '5656',
                '6102', '6104', '6108',
                '6403', '6405',
                '6654', '6655', '6656'
            ) THEN 'REVENDA'

            WHEN TRIM(TO_CHAR(U.CFOP)) IN (
                '5101', '5401', '5402',
                '5651', '5652', '5653',
                '6101', '6103', '6105', '6107',
                '6401', '6402',
                '6651', '6652', '6653'
            ) THEN 'FABRICACAO PROPRIA'

            ELSE 'OUTROS'
        END AS PERFIL_CFOP,

        CASE
            WHEN U.CSTCSOSN = 0 THEN
                   NVL(TRIM(TO_CHAR(U.CSTCSOSN)), '0')
                || '|ALIQ='    || NVL(TRIM(TO_CHAR(U.ALIQICMS)), '0')
                || '|MODBC='   || NVL(TRIM(TO_CHAR(U.MODBCICMS)), '0')

            ELSE
                   NVL(TRIM(TO_CHAR(U.CSTCSOSN)), '0')
                || '|REDBC='   || NVL(TRIM(TO_CHAR(U.PERREDBCICMS)), '0')
                || '|MODBC='   || NVL(TRIM(TO_CHAR(U.MODBCICMS)), '0')
                || '|MVA='     || NVL(TRIM(TO_CHAR(U.MVA)), '0')
                || '|REDBST='  || NVL(TRIM(TO_CHAR(U.PERREDBCST)), '0')
                || '|MODBCST=' || NVL(TRIM(TO_CHAR(U.MODBCICMSST)), '0')
                || '|DIF='     || NVL(TRIM(TO_CHAR(U.PERCDIF)), '0')
        END AS COMBINACAO_TRIB

    FROM UltimaTributacaoNCM U
),

/* =========================================================
   ANALISA DIFERENÇAS ENTRE CNPJs NO MESMO CONTEXTO FISCAL

   Exemplo FORA_ESTADO:
   NCM + SP->MG + INDFINAL + ORIGEM + CEST
   é analisado separadamente de
   NCM + SP->PR + INDFINAL + ORIGEM + CEST.
   ========================================================= */
AnaliseTGFPEM AS (
    SELECT
        NCM,
        CLASSIFICACAO,
        --UF_ANALISE,
        --INDFINAL,
        --ORIGEM_REGRA,  -- RETIRADO POIS NÃO É NECESSÁRIO NA COMBINACAO DA TGFPEM
        --CEST_REGRA,


        COUNT(DISTINCT CPFCNPJORIG)     AS QTD_CPFCNPJORIG,
        COUNT(DISTINCT PERFIL_CFOP)     AS QTD_PERFIS_CFOP,
        COUNT(DISTINCT COMBINACAO_TRIB) AS QTD_TRIBUTACOES

    FROM PerfilEParametrosPorCNPJ

    GROUP BY
        NCM,
        CLASSIFICACAO
        --UF_ANALISE,
        --INDFINAL,
        --ORIGEM_REGRA,  -- RETIRADO POIS NÃO É NECESSÁRIO NA COMBINACAO DA TGFPEM
        --CEST_REGRA
),

/* =========================================================
   CALCULA O STATUS DA REGRA CADASTRADA NA TGFICM
   ========================================================= */
ResultadoRegra AS (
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
        PEM.QTD_CPFCNPJORIG,
        PEM.QTD_PERFIS_CFOP,
        PEM.QTD_TRIBUTACOES,

        CASE
            WHEN AD.CLASSIFICACAO = 'FORA_ESTADO'
            THEN NVL(TRIM(TO_CHAR(AD.ORIGEM)), 'SEM_ORIGEM')
            ELSE 'DESCONSIDERA_ORIGEM'
        END AS ORIGEM_REGRA,

        CASE
            WHEN AD.CSTCSOSN IN (10, 30, 70)
            THEN NVL(TRIM(TO_CHAR(AD.CEST)), 'SEM_CEST')
            ELSE 'DESCONSIDERA_CEST'
        END AS CEST_REGRA,

        CASE
            WHEN AD.UFORIG <> AD.UFDEST_REGRA
             AND TRIM(TO_CHAR(AD.ORIGEM)) IN ('1', '2', '3', '8')
                THEN ICM.ALIQESTRANGEIRA
            ELSE ICM.ALIQUOTA
        END AS ALIQ_TGFICM,

        ICM.TIPRESTRICAO,

        CASE
            /* UF inválida não deve desaparecer por INNER JOIN */
            WHEN UFS_ORI.CODUF IS NULL OR UFS_DES.CODUF IS NULL
                THEN 'UF NÃO ENCONTRADA NA TSIUFS'

            /* POSSÍVEL ERRO */
            WHEN (
                /* CST 00 sem alíquota */
                TO_NUMBER(AD.CSTCSOSN) = 0
                AND AD.ALIQICMS = 0
                )

            OR (
                /* Dentro do estado com 4% */
                TO_NUMBER(AD.CSTCSOSN) = 0
                AND AD.UFORIG = AD.UFDEST_REGRA
                AND AD.ALIQICMS = 4
            )

            OR (
                /*
                Fora do estado:
                compara a alíquota encontrada com a alíquota
                padrão cadastrada na AD_ALIQ_ICMS_UF.
                */
            TO_NUMBER(AD.CSTCSOSN) = 0
            AND AD.UFORIG <> AD.UFDEST_REGRA

            /* Só compara quando existe a combinação UF origem/destino */
            AND ALQ.UFORIG IS NOT NULL

            AND NVL(AD.ALIQICMS, -999999) <>
                NVL(
                    CASE
                        /* Mercadoria de origem estrangeira */
                        WHEN NVL(TRIM(TO_CHAR(AD.ORIGEM)), '#')
                            IN ('1', '2', '3', '8')
                            THEN ALQ.ALIQICMSEX

                        /* Mercadoria de origem nacional */
                        ELSE ALQ.ALIQICMS
                    END,
                    -999999
                )
            )

            THEN 'POSSIVEL ERRO'

            /* REGRA NÃO CADASTRADA */
            WHEN ICM.ROWID IS NULL
                THEN 'CST / REGRA NÃO EXISTE NA TGFICM'

            /*
               ALÍQUOTA DIVERGENTE.
               NVL evita que NULL de um lado e valor do outro seja
               interpretado silenciosamente como OK.
            */
            WHEN NVL(AD.ALIQICMS, -999999) <>
                 NVL(
                    CASE
                        WHEN AD.UFORIG <> AD.UFDEST_REGRA
                         AND TRIM(TO_CHAR(AD.ORIGEM)) IN ('1', '2', '3', '8')
                            THEN ICM.ALIQESTRANGEIRA
                        ELSE ICM.ALIQUOTA
                    END,
                    -999999
                 )
                THEN 'ALIQUOTA DIVERGENTE'

            ELSE 'OK'
        END AS STATUS_REGRA

    FROM UltimaTributacaoNCM AD

    LEFT JOIN AnaliseTGFPEM PEM
       ON PEM.NCM           = AD.NCM
      AND PEM.CLASSIFICACAO = AD.CLASSIFICACAO
      --AND PEM.UF_ANALISE    = AD.UFDEST_REGRA
      /*AND NVL(PEM.INDFINAL, -999) = NVL(AD.INDFINAL, -999)
      AND PEM.ORIGEM_REGRA =
            CASE
                WHEN AD.CLASSIFICACAO = 'FORA_ESTADO'
                THEN NVL(TRIM(TO_CHAR(AD.ORIGEM)), 'SEM_ORIGEM')
                ELSE 'DESCONSIDERA_ORIGEM'
            END
      AND PEM.CEST_REGRA =
            CASE
                WHEN AD.CSTCSOSN IN (10, 30, 70)
                THEN NVL(TRIM(TO_CHAR(AD.CEST)), 'SEM_CEST')
                ELSE 'DESCONSIDERA_CEST'
            END*/

    LEFT JOIN AD_ALIQ_ICMS_UF ALQ ON TRIM(ALQ.UFORIG) = TRIM(AD.UFORIG) AND TRIM(ALQ.UFDEST) = TRIM(AD.UFDEST_REGRA)
    LEFT JOIN TSIUFS UFS_ORI ON UFS_ORI.UF = AD.UFORIG
    LEFT JOIN TSIUFS UFS_DES ON UFS_DES.UF = AD.UFDEST_REGRA
    LEFT JOIN TGFICM ICM
       ON ICM.UFORIG = UFS_ORI.CODUF
      AND ICM.UFDEST = UFS_DES.CODUF
      AND NVL(TO_NUMBER(AD.PERREDBCICMS), 0) = NVL(TO_NUMBER(ICM.REDBASE), 0)
      AND NVL(TO_NUMBER(AD.MVA), 0) = NVL(TO_NUMBER(ICM.MARGLUCRO), 0)
      AND TO_NUMBER(AD.CSTCSOSN) = TO_NUMBER(NVL(ICM.CODTRIB, ICM.CSOSN))
      AND (
        /* Consumidor final - regras base modelo.*/
        (AD.CSTCSOSN = 0 AND AD.INDFINAL = 1 AND (ICM.TIPRESTRICAO  = 'N' AND ICM.TIPRESTRICAO2 = 'S'))

        OR
        /*Não consumidor final - regras base modelo*/
        (AD.CSTCSOSN = 0 AND AD.INDFINAL = 0 AND (ICM.TIPRESTRICAO  = 'S' AND ICM.TIPRESTRICAO2  = 'S'))

        OR
        /* Consumidor final - outros CSTs.*/
        (AD.CSTCSOSN <> 0 AND AD.INDFINAL = 1 AND (ICM.TIPRESTRICAO <> 'U' AND ICM.TIPRESTRICAO  IN ('N','I')))

        OR
        /*Não consumidor final - outos CSTs*/
        (AD.CSTCSOSN <> 0 AND AD.INDFINAL = 0 AND (ICM.TIPRESTRICAO <> 'U' AND ICM.TIPRESTRICAO2  = 'S'))
    )

    WHERE EXISTS (SELECT 1 FROM TGFPRO P WHERE P.NCM = AD.NCM)
),

/* =========================================================
   STATUS_TGFPEM

   A divergência de STATUS_REGRA é avaliada dentro da mesma
   chave fiscal utilizada na comparação entre CNPJs.

   Dessa forma, uma divergência em SP->BA não faz SP->SC ser
   tratado como divergente automaticamente.
   ========================================================= */
ResultadoFinal AS (
    SELECT
        X.*,

        CASE
            /*
               TGFPEM só faz sentido quando existe mais de um
               CPFCNPJORIG no mesmo contexto fiscal.
            */
            WHEN NVL(X.QTD_CPFCNPJORIG, 0) <= 1
                THEN 'OK'

            /*
               Se todas as linhas desse MESMO contexto fiscal
               estiverem OK ou POSSIVEL ERRO, não cria TGFPEM.
            */
            WHEN X.TEM_DIVERGENCIA_REGRA = 0
                THEN 'OK'

            WHEN X.QTD_PERFIS_CFOP > 1
             AND X.QTD_TRIBUTACOES > 1
                THEN 'TGFPEM_CFOP_CST'

            WHEN X.QTD_PERFIS_CFOP > 1
             AND X.QTD_TRIBUTACOES = 1
                THEN 'TGFPEM_CFOP'

            WHEN X.QTD_PERFIS_CFOP = 1
             AND X.QTD_TRIBUTACOES > 1
                THEN 'TGFPEM_CST'

            ELSE 'OK'
        END AS STATUS_TGFPEM

    FROM (
        SELECT
            R.*,

            MAX(
                CASE
                    WHEN R.STATUS_REGRA NOT IN ('OK', 'POSSIVEL ERRO')
                         OR R.STATUS_REGRA IS NULL
                    THEN 1
                    ELSE 0
                END
            ) OVER (
                PARTITION BY
                    R.NCM,
                    R.CLASSIFICACAO,
                    R.UFDEST_REGRA,
                    R.INDFINAL,
                    R.ORIGEM_REGRA,
                    R.CEST_REGRA
            ) AS TEM_DIVERGENCIA_REGRA

        FROM ResultadoRegra R
    ) X
)

SELECT
    CHAVE,
    SEQUENCIA,
    CPFCNPJORIG,
    DATA,
QTD_TRIBUTACOES,
QTD_CPFCNPJORIG,
QTD_PERFIS_CFOP,
    NCM,
    UFORIG,
    UFDEST,
    UFDEST_REGRA,
    CSTCSOSN,
    MODBCICMS,
    INDFINAL,
    ALIQICMS,
    PERREDBCICMS,
    MVA,
    MODBCICMSST,
    PERREDBCST,
    PERCDIF,
    ORIGEM,
    CFOP,
    CEST,
    MOTDESICMS,
    CLASSIFICACAO,
    ALIQ_TGFICM,
    TIPRESTRICAO,
    STATUS_REGRA,
    STATUS_TGFPEM

FROM ResultadoFinal
ORDER BY
    STATUS_REGRA,
    STATUS_TGFPEM,
    NCM,
    UFORIG,
    UFDEST_REGRA,
    CPFCNPJORIG