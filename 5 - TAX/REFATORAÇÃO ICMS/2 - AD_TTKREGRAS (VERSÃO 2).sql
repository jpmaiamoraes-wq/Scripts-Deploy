CREATE TABLE AD_TTKREGRAS
as
WITH ContextosNecessarios AS (
    SELECT DISTINCT
        A.CPFCNPJORIG,
        A.CLASSIFICACAO,
        A.UFORIG,
        A.UFDEST_REGRA,
        A.NCM,

        CASE
            WHEN A.CLASSIFICACAO = 'FORA_ESTADO'
                THEN NVL(TO_CHAR(A.ORIGEM), 'SEM_ORIGEM')
            ELSE 'DESCONSIDERA_ORIGEM'
        END AS ORIGEM_REGRA

    FROM AD_TTKPITI A
    WHERE
        /* Existe algo que efetivamente precisa ser criado/corrigido */
        (
               A.STATUS_REGRA NOT IN ('OK', 'POSSIVEL ERRO')
            OR A.STATUS_REGRA IS NULL
            OR A.STATUS_TGFPEM <> 'OK'
            OR A.STATUS_TGFPEM IS NULL
        )

        OR

        /*
           Mesmo que individualmente estejam OK,
           se existem INDFINAL 0 e 1 com CST diferente
           precisamos analisar o conjunto.
        */
        EXISTS (
            SELECT 1
            FROM AD_TTKPITI B
            WHERE B.CPFCNPJORIG = A.CPFCNPJORIG
              AND B.CLASSIFICACAO = A.CLASSIFICACAO
              AND B.UFORIG = A.UFORIG
              AND B.UFDEST_REGRA = A.UFDEST_REGRA
              AND B.NCM = A.NCM

              AND NVL(B.INDFINAL, -1)
                  <> NVL(A.INDFINAL, -1)

              AND NVL(B.CST_COMPARACAO, -999)
                  <> NVL(A.CST_COMPARACAO, -999)

              AND (
                    A.CLASSIFICACAO = 'DENTRO_ESTADO'

                    OR NVL(TO_CHAR(B.ORIGEM), 'SEM_ORIGEM')
                       = NVL(TO_CHAR(A.ORIGEM), 'SEM_ORIGEM')
                  )
        )
),


/* ============================================================
   BASE QUE EFETIVAMENTE PARTICIPA DA CRIAÇÃO DAS REGRAS

   Essa separação é importante porque a análise do GRUPOICMS2
   deve utilizar exatamente o mesmo universo da AD_TTKREGRAS.
   ============================================================ */
BaseContexto AS (
    SELECT A.*
    FROM AD_TTKPITI A

    INNER JOIN ContextosNecessarios C
        ON C.CPFCNPJORIG = A.CPFCNPJORIG
       AND C.CLASSIFICACAO = A.CLASSIFICACAO
       AND C.UFORIG = A.UFORIG
       AND C.UFDEST_REGRA = A.UFDEST_REGRA
       AND C.NCM = A.NCM

       AND C.ORIGEM_REGRA =
           CASE
               WHEN A.CLASSIFICACAO = 'FORA_ESTADO'
                   THEN NVL(TO_CHAR(A.ORIGEM), 'SEM_ORIGEM')
               ELSE 'DESCONSIDERA_ORIGEM'
           END
),


/* ============================================================
   CST ENCONTRADO POR NCM + UF DESTINO

   Não considera CPFCNPJORIG.

   Exemplo:
       NCM A | SP | 40
       NCM A | MG | 40
       NCM A | RJ | 40

   Nesse cenário existe apenas um CST para o NCM.
   ============================================================ */
CSTPorDestino AS (
    SELECT DISTINCT
        A.NCM,
        A.UFDEST_REGRA,
        A.CST_COMPARACAO

    FROM BaseContexto A

    WHERE A.CLASSIFICACAO = 'FORA_ESTADO'
      AND A.NCM IS NOT NULL
      AND A.CST_COMPARACAO IS NOT NULL
),


/* ============================================================
   PERFIL FINAL DO NCM FORA DO ESTADO

   Conta quantos CSTs diferentes o NCM possui considerando
   todas as UFs de destino presentes na análise.

   1 CST  -> pode avaliar GRUPOICMS2
   >1 CST -> obrigatoriamente NCM
   ============================================================ */
PerfilNCMFora AS (
    SELECT
        A.NCM,
        COUNT(DISTINCT A.CST_COMPARACAO) AS QTD_CSTS_FORA

    FROM CSTPorDestino A

    GROUP BY A.NCM
),


/* ============================================================
   BASE FINAL COM DECISÃO PRÉVIA DO GRUPOICMS2
   ============================================================ */
BaseAnalise AS (
    SELECT
        A.*,

        NVL(P.QTD_CSTS_FORA, 0) AS QTD_CSTS_FORA,

        CASE
            /*
               Para ser candidato:

               1. Operação interestadual;
               2. NCM possuir apenas um CST;
               3. CST ser permitido para GRUPOICMS2.

               A validação específica do MODBCICMSST para
               CST 10 ocorre na criação da restrição.
            */
            WHEN A.CLASSIFICACAO = 'FORA_ESTADO'
             AND P.QTD_CSTS_FORA = 1
             AND A.CST_COMPARACAO IN (10, 40, 41, 60, 90)
                THEN 'S'

            ELSE 'N'
        END AS CANDIDATO_GRUPOICMS2

    FROM BaseContexto A

    LEFT JOIN PerfilNCMFora P
        ON P.NCM = A.NCM
)


SELECT
    AD.*,

    /* =========================================================
       CODRESTRICAO
       ========================================================= */
    CASE

        /* =====================================================
           DENTRO DO ESTADO
           ===================================================== */

        WHEN AD.CLASSIFICACAO = 'DENTRO_ESTADO' AND AD.CST_COMPARACAO = 0 THEN TO_CHAR(AD.ALIQICMS)
        WHEN AD.CLASSIFICACAO = 'DENTRO_ESTADO' AND AD.CST_COMPARACAO = 10 THEN TO_CHAR(AD.CST_COMPARACAO ||LPAD(TO_CHAR(ROUND(NVL(AD.MVA, 0) * 100),'FM9999999990'),4,'0'))
        WHEN AD.CLASSIFICACAO = 'DENTRO_ESTADO' AND AD.CST_COMPARACAO = 20 THEN TO_CHAR(AD.CST_COMPARACAO ||LPAD(TO_CHAR(ROUND(NVL(AD.PERREDBCICMS, 0) * 100),'FM9999999990'),4,'0'))
        WHEN AD.CLASSIFICACAO = 'DENTRO_ESTADO' AND AD.CST_COMPARACAO = 30 THEN TO_CHAR(AD.CST_COMPARACAO ||LPAD(TO_CHAR(ROUND(NVL(AD.MVA, 0) * 100),'FM9999999990'),4,'0'))
        WHEN AD.CLASSIFICACAO = 'DENTRO_ESTADO' AND AD.CST_COMPARACAO = 40 THEN '400000'
        WHEN AD.CLASSIFICACAO = 'DENTRO_ESTADO' AND AD.CST_COMPARACAO = 41 THEN '410000'
        WHEN AD.CLASSIFICACAO = 'DENTRO_ESTADO' AND AD.CST_COMPARACAO = 51 THEN TO_CHAR(AD.CST_COMPARACAO ||LPAD(TO_CHAR(ROUND(NVL(AD.PERCDIF, 0) * 100),'FM9999999990'),4,'0'))
        WHEN AD.CLASSIFICACAO = 'DENTRO_ESTADO' AND AD.CST_COMPARACAO = 60 THEN '600000'
        WHEN AD.CLASSIFICACAO = 'DENTRO_ESTADO' AND AD.CST_COMPARACAO = 70 THEN TO_CHAR(AD.CST_COMPARACAO ||LPAD(TO_CHAR(ROUND(NVL(AD.PERREDBCICMS, 0) * 100),'FM9999999990'),4,'0'))
        WHEN AD.CLASSIFICACAO = 'DENTRO_ESTADO' AND AD.CST_COMPARACAO = 90 THEN '900000'

        /* =====================================================
           FORA DO ESTADO
           GRUPOICMS2
           ===================================================== */

        /*
           CST 10 somente pode utilizar GRUPOICMS2
           quando MODBCICMSST <> 4.
        */
        WHEN AD.CLASSIFICACAO = 'FORA_ESTADO' AND AD.CANDIDATO_GRUPOICMS2 = 'S' AND AD.CST_COMPARACAO = 10 AND NVL(AD.MODBCICMSST, -1) <> 4 THEN '100000'

        /*
           CSTs que podem utilizar diretamente o GRUPOICMS2,
           desde que o NCM tenha apenas um CST em todas as UFs.
        */
        WHEN AD.CLASSIFICACAO = 'FORA_ESTADO' AND AD.CANDIDATO_GRUPOICMS2 = 'S' AND AD.CST_COMPARACAO = 40 THEN '400000'
        WHEN AD.CLASSIFICACAO = 'FORA_ESTADO' AND AD.CANDIDATO_GRUPOICMS2 = 'S' AND AD.CST_COMPARACAO = 41 THEN '410000'
        WHEN AD.CLASSIFICACAO = 'FORA_ESTADO' AND AD.CANDIDATO_GRUPOICMS2 = 'S' AND AD.CST_COMPARACAO = 60 THEN '600000'
        WHEN AD.CLASSIFICACAO = 'FORA_ESTADO' AND AD.CANDIDATO_GRUPOICMS2 = 'S' AND AD.CST_COMPARACAO = 90 THEN '900000'


        /* =====================================================
           FORA DO ESTADO
           FALLBACK POR NCM
           ===================================================== */

        /*
           Caso não possa utilizar GRUPOICMS2,
           permanece utilizando o NCM.

           Isso contempla:

           - NCM com mais de um CST entre as UFs;
           - CST 10 com MODBCICMSST = 4;
           - CSTs não elegíveis para GRUPOICMS2.
        */
        WHEN AD.CLASSIFICACAO = 'FORA_ESTADO' AND AD.CST_COMPARACAO IN (10, 20, 30, 40, 41, 51, 60, 70, 90) THEN TO_CHAR(AD.NCM)
        ELSE NULL
    END AS CODRESTRICAO,


    /* =========================================================
       TIPORESTRICAO
       ========================================================= */
    CASE

        /* Dentro do estado -> GRUPOICMS */
        WHEN AD.CLASSIFICACAO = 'DENTRO_ESTADO' AND AD.CST_COMPARACAO IN (0, 10, 20, 30, 40, 41, 51, 60, 70, 90) THEN 'I'


        /* =====================================================
           Fora do estado -> GRUPOICMS2
           ===================================================== */

        WHEN AD.CLASSIFICACAO = 'FORA_ESTADO' AND AD.CANDIDATO_GRUPOICMS2 = 'S' AND AD.CST_COMPARACAO = 10 AND NVL(AD.MODBCICMSST, -1) <> 4 THEN 'K'
        WHEN AD.CLASSIFICACAO = 'FORA_ESTADO' AND AD.CANDIDATO_GRUPOICMS2 = 'S' AND AD.CST_COMPARACAO IN (40, 41, 60, 90) THEN 'K'


        /* =====================================================
           Fora do estado -> NCM
           ===================================================== */

        WHEN AD.CLASSIFICACAO = 'FORA_ESTADO' AND AD.CST_COMPARACAO IN (10, 20, 30, 40, 41, 51, 60, 70, 90)THEN 'H'
        ELSE NULL
    END AS TIPORESTRICAO

FROM BaseAnalise AD;