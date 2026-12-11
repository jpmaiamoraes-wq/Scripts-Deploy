INSERT INTO TGFPEM (
    CODEMP,
    CODPROD,
    USOPROD,
    TEMICMS,
    CALCDIFAL,
    TIPSUBST,
    GRUPOICMS,
    GRUPOICMS2
)

WITH DADOS_EMPRESA AS (
    /* =========================================================
       1. CONSOLIDA OS GRUPOS POR EMPRESA / NCM / CEST.

       Para CST 10, 30 e 70, CEST_REGRA identifica qual
       grupo pertence a cada CEST.

       Para os demais CSTs:
       CEST_REGRA = 'DESCONSIDERA_CEST'.
       ========================================================= */
    SELECT
        AD.CPFCNPJORIG,
        AD.NCM,
        AD.CEST_REGRA,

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
        ) AS GRUPOICMS2_NOVO,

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

    GROUP BY
        AD.CPFCNPJORIG,
        AD.NCM,
        AD.CEST_REGRA

    /*
        Continua impedindo uma configuração ambígua,
        mas agora a validação é feita dentro do mesmo CEST.
    */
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
),


/* =============================================================
   NCM COM NECESSIDADE DE TGFPEM
   (pelo menos uma linha STATUS_TGFPEM <> 'OK')
   ============================================================= */

REGRAS_TGFPEM AS (
    /* =========================================================
       2. IDENTIFICA AS EXCEÇÕES DA TGFPEM TAMBÉM POR CEST.
       ========================================================= */
    SELECT
        AD.CPFCNPJORIG,
        AD.NCM,

        CASE
            WHEN AD.CST_COMPARACAO IN (10, 30, 70)
                THEN NVL(TRIM(TO_CHAR(AD.CEST)), 'SEM_CEST')
            ELSE 'DESCONSIDERA_CEST'
        END AS CEST_REGRA,

        /*
            Indica se a divergência envolve o perfil do CFOP
            e, consequentemente, o USOPROD.
        */
        MAX(
            CASE
                WHEN AD.STATUS_TGFPEM IN (
                    'TGFPEM_CFOP',
                    'TGFPEM_CFOP_CST'
                )
                THEN 1
                ELSE 0
            END
        ) AS ALTERA_USOPROD,

        /*
            R = Revenda
            V = Fabricação própria
        */
        MAX(
            CASE
                WHEN AD.STATUS_TGFPEM IN (
                    'TGFPEM_CFOP',
                    'TGFPEM_CFOP_CST'
                )
                THEN
                    CASE
                        WHEN TRIM(TO_CHAR(AD.CFOP)) IN (
                            '5102', '5403', '5405', '5409',
                            '5654', '5655', '5656',
                            '6102', '6104', '6108',
                            '6403', '6405',
                            '6654', '6655', '6656'
                        )
                        THEN 'R'

                        WHEN TRIM(TO_CHAR(AD.CFOP)) IN (
                            '5101', '5401', '5402',
                            '5651', '5652', '5653',
                            '6101', '6103', '6105', '6107',
                            '6401', '6402',
                            '6651', '6652', '6653'
                        )
                        THEN 'V'
                    END
            END
        ) AS USOPROD_NOVO,

        MAX(AD.DATA)      AS DATA_FONTE,
        MAX(AD.SEQUENCIA) AS SEQUENCIA_FONTE,
        MAX(AD.CHAVE)     AS CHAVE_FONTE

    FROM AD_TTKPITI AD

    WHERE NVL(AD.STATUS_TGFPEM, 'OK') <> 'OK'

      AND (
            /*
                Divergência de CFOP (USOPROD):
                a empresa entra na TGFPEM independentemente do
                STATUS_REGRA e de existir grupo novo na
                AD_PRODUTOS.

                Ex.: empresa do Simples com CSOSN 102 (CST 00)
                e CFOP de industrialização, enquanto outra
                empresa vende o mesmo NCM como revenda.
                A linha do CST 00 costuma vir como
                'POSSIVEL ERRO' e não gera linha na AD_PRODUTOS,
                mas o USOPROD ainda precisa ser gravado.
            */
            AD.STATUS_TGFPEM IN (
                'TGFPEM_CFOP',
                'TGFPEM_CFOP_CST'
            )

            OR

            /*
                Divergência apenas de tributação:
                mantém a regra anterior.
            */
            (
                NVL(AD.STATUS_REGRA, 'OK') <> 'OK'

                AND EXISTS (
                    SELECT 1
                    FROM AD_PRODUTOS PRO

                    WHERE PRO.NCM = AD.NCM
                      AND PRO.UFORIG = AD.UFORIG
                      AND PRO.UFDEST = AD.UFDEST
                      AND PRO.CODTRIB = AD.CST_COMPARACAO

                      AND PRO.CEST_REGRA =
                            CASE
                                WHEN AD.CST_COMPARACAO IN (10, 30, 70)
                                    THEN NVL(TRIM(TO_CHAR(AD.CEST)), 'SEM_CEST')
                                ELSE 'DESCONSIDERA_CEST'
                            END
                )
            )
      )

    GROUP BY
        AD.CPFCNPJORIG,
        AD.NCM,

        CASE
            WHEN AD.CST_COMPARACAO IN (10, 30, 70)
                THEN NVL(TRIM(TO_CHAR(AD.CEST)), 'SEM_CEST')
            ELSE 'DESCONSIDERA_CEST'
        END

    /*
        Impede a criação de configuração ambígua quando,
        dentro do mesmo NCM + CEST, houver simultaneamente
        perfil de revenda e fabricação própria.
    */
    HAVING COUNT(
        DISTINCT CASE
            WHEN AD.STATUS_TGFPEM IN (
                'TGFPEM_CFOP',
                'TGFPEM_CFOP_CST'
            )
            THEN
                CASE
                    WHEN TRIM(TO_CHAR(AD.CFOP)) IN (
                        '5102', '5403', '5405', '5409',
                        '5654', '5655', '5656',
                        '6102', '6104', '6108',
                        '6403', '6405',
                        '6654', '6655', '6656'
                    )
                    THEN 'R'

                    WHEN TRIM(TO_CHAR(AD.CFOP)) IN (
                        '5101', '5401', '5402',
                        '5651', '5652', '5653',
                        '6101', '6103', '6105', '6107',
                        '6401', '6402',
                        '6651', '6652', '6653'
                    )
                    THEN 'V'
                END
        END
    ) <= 1
),


DADOS_CONSOLIDADOS AS (
    /* =========================================================
       3. UNE A EXCEÇÃO DA TGFPEM AOS GRUPOS DO MESMO CEST.
       ========================================================= */
    SELECT
        R.CPFCNPJORIG,
        R.NCM,
        R.CEST_REGRA,
        R.ALTERA_USOPROD,
        R.USOPROD_NOVO,
        D.GRUPOICMS_NOVO,
        D.GRUPOICMS2_NOVO,

        NVL(D.DATA_FONTE, R.DATA_FONTE) AS DATA_FONTE,
        NVL(D.SEQUENCIA_FONTE, R.SEQUENCIA_FONTE) AS SEQUENCIA_FONTE,
        NVL(D.CHAVE_FONTE, R.CHAVE_FONTE) AS CHAVE_FONTE

    FROM REGRAS_TGFPEM R

    LEFT JOIN DADOS_EMPRESA D
        ON D.CPFCNPJORIG = R.CPFCNPJORIG
       AND D.NCM         = R.NCM
       AND D.CEST_REGRA  = R.CEST_REGRA
),


/* =============================================================
   DEMAIS EMPRESAS / NCMs (SEM DIVERGÊNCIA)

   REGRA DE SEPARAÇÃO ENTRE SCRIPT 6 E SCRIPT 7
   (decisão GLOBAL, não por NCM, e sem considerar o CST):

   - Se existir pelo menos uma linha STATUS_TGFPEM <> 'OK'
     na AD_TTKPITI, TODOS os grupos da AD_PRODUTOS são
     gravados por empresa na TGFPEM, inclusive dos NCMs e
     empresas sem divergência. O script 6 não atualiza nada.

   - Se não existir nenhuma, este bloco não retorna linhas
     e o script 6 (MERGE TGFPRO) é quem atualiza.

   Entram aqui as combinações EMPRESA + NCM + CEST que ainda
   não vieram de DADOS_CONSOLIDADOS, para não duplicar.

   USOPROD: se a mesma empresa + NCM teve divergência de CFOP
   em DADOS_CONSOLIDADOS (outro CEST), reaproveita o USOPROD
   definido lá, desde que seja único. Caso contrário, mantém
   o USOPROD do produto.

   ATENÇÃO: o EXISTS global abaixo deve ser o inverso exato
   do NOT EXISTS do script 6.
   ============================================================= */

USOPROD_EMPRESA_NCM AS (
    SELECT
        R.CPFCNPJORIG,
        R.NCM,
        MAX(R.ALTERA_USOPROD) AS ALTERA_USOPROD,

        CASE
            WHEN COUNT(DISTINCT R.USOPROD_NOVO) = 1
                THEN MAX(R.USOPROD_NOVO)
        END AS USOPROD_NOVO

    FROM REGRAS_TGFPEM R

    GROUP BY
        R.CPFCNPJORIG,
        R.NCM
),


DADOS_SEM_DIVERGENCIA AS (
    SELECT
        D.CPFCNPJORIG,
        D.NCM,
        D.CEST_REGRA,

        NVL(U.ALTERA_USOPROD, 0) AS ALTERA_USOPROD,
        U.USOPROD_NOVO,

        D.GRUPOICMS_NOVO,
        D.GRUPOICMS2_NOVO,

        D.DATA_FONTE,
        D.SEQUENCIA_FONTE,
        D.CHAVE_FONTE

    FROM DADOS_EMPRESA D

    LEFT JOIN USOPROD_EMPRESA_NCM U
        ON U.CPFCNPJORIG = D.CPFCNPJORIG
       AND U.NCM         = D.NCM

    /* Chave global: existe necessidade de TGFPEM na base */
    WHERE EXISTS (
            SELECT 1
            FROM AD_TTKPITI T
            WHERE NVL(T.STATUS_TGFPEM, 'OK') <> 'OK'
          )

      /* Não duplica o que já veio da parte com divergência */
      AND NOT EXISTS (
            SELECT 1
            FROM DADOS_CONSOLIDADOS C
            WHERE C.CPFCNPJORIG = D.CPFCNPJORIG
              AND C.NCM         = D.NCM
              AND C.CEST_REGRA  = D.CEST_REGRA
          )
),


DADOS_FINAIS AS (
    /* =========================================================
       4. JUNTA AS DUAS ORIGENS.

       - DADOS_CONSOLIDADOS: empresas/NCMs com divergência
         (STATUS_TGFPEM <> 'OK'), incluindo USOPROD;
       - DADOS_SEM_DIVERGENCIA: todas as demais empresas/NCMs
         com grupo na AD_PRODUTOS, somente quando existe
         necessidade de TGFPEM na base.

       Os conjuntos são disjuntos por EMPRESA + NCM + CEST.
       ========================================================= */
    SELECT
        CPFCNPJORIG, NCM, CEST_REGRA,
        ALTERA_USOPROD, USOPROD_NOVO,
        GRUPOICMS_NOVO, GRUPOICMS2_NOVO,
        DATA_FONTE, SEQUENCIA_FONTE, CHAVE_FONTE
    FROM DADOS_CONSOLIDADOS

    UNION ALL

    SELECT
        CPFCNPJORIG, NCM, CEST_REGRA,
        ALTERA_USOPROD, USOPROD_NOVO,
        GRUPOICMS_NOVO, GRUPOICMS2_NOVO,
        DATA_FONTE, SEQUENCIA_FONTE, CHAVE_FONTE
    FROM DADOS_SEM_DIVERGENCIA
),


CANDIDATOS_PRODUTO AS (
    /* =========================================================
       5. LOCALIZA O PRODUTO CORRETO.

       Prioridade:
       1) NCM + CEST exato;
       2) regra que desconsidera CEST;
       3) se não houver correspondência, aplica a primeira
          regra disponível pelo critério de recência.
       ========================================================= */
    SELECT
        EMP.CODEMP,
        PRO.CODPROD,

        CASE
            WHEN D.ALTERA_USOPROD = 1
             AND D.USOPROD_NOVO IS NOT NULL
            THEN D.USOPROD_NOVO
            ELSE PRO.USOPROD
        END AS USOPROD,

        /*
            Quando a empresa entra na TGFPEM apenas por causa
            do CFOP (ex.: CST 00 sem grupo novo), preserva o
            grupo atual do produto em vez de gravar NULL.
        */
        NVL(D.GRUPOICMS_NOVO,  PRO.GRUPOICMS)  AS GRUPOICMS_NOVO,
        NVL(D.GRUPOICMS2_NOVO, PRO.GRUPOICMS2) AS GRUPOICMS2_NOVO,

        ROW_NUMBER() OVER (
            PARTITION BY
                EMP.CODEMP,
                PRO.CODPROD

            ORDER BY
                CASE
                    WHEN D.CEST_REGRA <> 'DESCONSIDERA_CEST'
                     AND D.CEST_REGRA =
                         NVL(TRIM(TO_CHAR(PRO.CODESPECST)), 'SEM_CEST')
                        THEN 1

                    WHEN D.CEST_REGRA = 'DESCONSIDERA_CEST'
                        THEN 2

                    ELSE 3
                END,

                D.DATA_FONTE DESC NULLS LAST,
                D.SEQUENCIA_FONTE DESC NULLS LAST,
                D.CHAVE_FONTE DESC NULLS LAST,
                D.CEST_REGRA
        ) AS RN

    FROM DADOS_FINAIS D

    INNER JOIN TSIEMP EMP
        ON EMP.CGC = D.CPFCNPJORIG

    INNER JOIN TGFPRO PRO
        ON PRO.NCM = D.NCM
)


SELECT
    C.CODEMP,
    C.CODPROD,
    C.USOPROD,
    'S' AS TEMICMS,
    'S' AS CALCDIFAL,
    'N' AS TIPSUBST,
    C.GRUPOICMS_NOVO  AS GRUPOICMS,
    C.GRUPOICMS2_NOVO AS GRUPOICMS2

FROM CANDIDATOS_PRODUTO C

WHERE C.RN = 1

  AND NOT EXISTS (
        SELECT 1
        FROM TGFPEM PEM
        WHERE PEM.CODEMP  = C.CODEMP
          AND PEM.CODPROD = C.CODPROD
  );
