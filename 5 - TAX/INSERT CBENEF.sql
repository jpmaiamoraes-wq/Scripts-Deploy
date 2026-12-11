DECLARE

    V_NUMBEN      NUMBER;
    V_JSON        CLOB;
    V_EXPRESSAO   CLOB;
    V_JSON_OK     NUMBER;
    V_QTD_NCM     NUMBER;


    /* =========================================================
       ADICIONA VARCHAR2 EM CLOB
       ========================================================= */
    PROCEDURE APPEND_TEXT (
        P_CLOB IN OUT NOCOPY CLOB,
        P_TEXT IN VARCHAR2
    ) IS
    BEGIN
        IF P_TEXT IS NOT NULL THEN
            DBMS_LOB.WRITEAPPEND(
                P_CLOB,
                LENGTH(P_TEXT),
                P_TEXT
            );
        END IF;
    END;


    /* =========================================================
       ADICIONA CLOB EM CLOB
       ========================================================= */
    PROCEDURE APPEND_CLOB (
        P_DEST IN OUT NOCOPY CLOB,
        P_SRC  IN CLOB
    ) IS
    BEGIN
        IF P_SRC IS NOT NULL THEN
            DBMS_LOB.APPEND(
                P_DEST,
                P_SRC
            );
        END IF;
    END;


BEGIN

    /* =========================================================
       NUMBEN ATUAL
       ========================================================= */
    SELECT NVL(MAX(NUMBEN), 0)
      INTO V_NUMBEN
      FROM TGFBEN;


    /* =========================================================
       LOOP DAS REGRAS
       ========================================================= */
    FOR R IN (

        WITH TTKBase AS (
            SELECT
                EMP.CODEMP,

                LPAD(
                    REGEXP_REPLACE(
                        TRIM(TO_CHAR(PITI.CPFCNPJORIG)),
                        '[^0-9]',
                        ''
                    ),
                    14,
                    '0'
                ) AS CPFCNPJORIG,

                PITI.UFORIG,
                PITI.CBENEFUF,
                PITI.CSTCSOSN,
                PITI.CFOP,
                PITI.NCM,
                EMP.SIMPLES,
                PITI.DATA,
                PITI.ROWID AS RID,

                /* =============================================
                   NCM NORMALIZADO
                   ============================================= */
                CASE
                    WHEN PITI.NCM IS NOT NULL
                    THEN
                        LPAD(
                            REGEXP_REPLACE(
                                TRIM(
                                    CAST(
                                        PITI.NCM AS VARCHAR2(30)
                                    )
                                ),
                                '[^0-9]',
                                ''
                            ),
                            8,
                            '0'
                        )
                END AS NCM_FORMATADO,


                /* =============================================
                   INDOPINTEST
                   ============================================= */
                CASE
                    WHEN PITI.CFOP >= 6000
                    THEN 'S'
                    ELSE 'N'
                END AS INDOPINTEST,


                /* =============================================
                   CLASSIFICAÇÃO EXATA DA AD_TTKPITI
                   ============================================= */
                CASE

                    WHEN TRIM(TO_CHAR(PITI.CFOP)) IN (
                        '5101',
                        '5102',
                        '5401',
                        '5402',
                        '5403',
                        '5404',
                        '5405',
                        '5409',
                        '5651',
                        '5652',
                        '5653',
                        '5654',
                        '5655',
                        '5656'
                    )
                    THEN 'DENTRO_ESTADO'


                    WHEN TRIM(TO_CHAR(PITI.CFOP)) IN (
                        '6101',
                        '6102',
                        '6103',
                        '6104',
                        '6105',
                        '6107',
                        '6108',
                        '6401',
                        '6402',
                        '6403',
                        '6404',
                        '6405',
                        '6651',
                        '6652',
                        '6653',
                        '6654',
                        '6655',
                        '6656'
                    )
                    THEN 'FORA_ESTADO'


                    ELSE
                        'OUTROS_CFOPS'

                END AS CLASSIFICACAO

            FROM TTKPITI PITI

            JOIN TSIEMP EMP
              ON LPAD(
                     REGEXP_REPLACE(
                         TRIM(TO_CHAR(EMP.CGC)),
                         '[^0-9]',
                         ''
                     ),
                     14,
                     '0'
                 )
               =
                 LPAD(
                     REGEXP_REPLACE(
                         TRIM(TO_CHAR(PITI.CPFCNPJORIG)),
                         '[^0-9]',
                         ''
                     ),
                     14,
                     '0'
                 )

            WHERE PITI.CFOP >= 5000

              AND PITI.CBENEFUF IS NOT NULL

              AND PITI.CBENEFUF <> 'SEM CBENEF'

              AND TRIM(
                      TO_CHAR(PITI.CSTCSOSN)
                  ) <> '00'
        ),


        /* =====================================================
           ÚLTIMA OCORRÊNCIA DO cBENEF PARA O NCM/CFOP/CST
           ===================================================== */
        Movimentacoes AS (
            SELECT
                B.*,

                ROW_NUMBER() OVER (
                    PARTITION BY
                        B.CPFCNPJORIG,
                        B.NCM_FORMATADO,
                        B.CFOP,
                        B.CSTCSOSN

                    ORDER BY
                        B.DATA DESC,
                        B.RID DESC
                ) AS RN

            FROM TTKBase B
        ),


        RegraRecenteTTKPITI AS (
            SELECT
                CODEMP,
                CPFCNPJORIG,
                UFORIG,
                CBENEFUF,
                CSTCSOSN,
                CFOP,
                NCM_FORMATADO,
                INDOPINTEST,
                CLASSIFICACAO,
                SIMPLES,
                DATA

            FROM Movimentacoes

            WHERE RN = 1
        ),


        /* =====================================================
           BASE DA AD_TTKPITI

           IMPORTANTE:

           Aqui carregamos:
           - CPFCNPJORIG
           - NCM
           - CLASSIFICACAO
           - UFDEST_REGRA
           - INDFINAL

           porque esses campos podem representar cenários
           tributários diferentes simultaneamente válidos.
           ===================================================== */
        ADBase AS (
            SELECT
                LPAD(
                    REGEXP_REPLACE(
                        TRIM(TO_CHAR(AD.CPFCNPJORIG)),
                        '[^0-9]',
                        ''
                    ),
                    14,
                    '0'
                ) AS CPFCNPJORIG,

                LPAD(
                    REGEXP_REPLACE(
                        TRIM(
                            CAST(
                                AD.NCM AS VARCHAR2(30)
                            )
                        ),
                        '[^0-9]',
                        ''
                    ),
                    8,
                    '0'
                ) AS NCM_FORMATADO,

                AD.CSTCSOSN,

                AD.CFOP,

                AD.INDFINAL,

                AD.UFDEST_REGRA,

                AD.DATA,

                AD.CHAVE,

                AD.SEQUENCIA,


                CASE

                    WHEN TRIM(TO_CHAR(AD.CFOP)) IN (
                        '5101',
                        '5102',
                        '5401',
                        '5402',
                        '5403',
                        '5404',
                        '5405',
                        '5409',
                        '5651',
                        '5652',
                        '5653',
                        '5654',
                        '5655',
                        '5656'
                    )
                    THEN 'DENTRO_ESTADO'


                    WHEN TRIM(TO_CHAR(AD.CFOP)) IN (
                        '6101',
                        '6102',
                        '6103',
                        '6104',
                        '6105',
                        '6107',
                        '6108',
                        '6401',
                        '6402',
                        '6403',
                        '6404',
                        '6405',
                        '6651',
                        '6652',
                        '6653',
                        '6654',
                        '6655',
                        '6656'
                    )
                    THEN 'FORA_ESTADO'


                    ELSE
                        'OUTROS_CFOPS'

                END AS CLASSIFICACAO

            FROM AD_TTKPITI AD

            WHERE AD.NCM IS NOT NULL
              AND AD.CSTCSOSN IS NOT NULL
        ),


        /* =====================================================
           ÚLTIMA REGRA DE CADA CENÁRIO DA AD

           ESSA É A PRINCIPAL ALTERAÇÃO.

           Antes:
               pegávamos apenas um CST para o NCM.

           Agora:

               CPFCNPJORIG
               + NCM
               + CLASSIFICACAO
               + UFDEST_REGRA
               + INDFINAL

           podem manter CSTs diferentes simultaneamente.
           ===================================================== */
        ADCenariosAtuais AS (
            SELECT
                CPFCNPJORIG,
                NCM_FORMATADO,
                CLASSIFICACAO,
                UFDEST_REGRA,
                INDFINAL,
                CSTCSOSN,
                DATA,
                CFOP

            FROM (
                SELECT
                    A.*,

                    ROW_NUMBER() OVER (
                        PARTITION BY
                            A.CPFCNPJORIG,
                            A.NCM_FORMATADO,
                            A.CLASSIFICACAO,
                            A.UFDEST_REGRA,
                            A.INDFINAL

                        ORDER BY
                            A.DATA DESC,
                            A.CHAVE DESC,
                            A.SEQUENCIA DESC
                    ) AS RN_AD

                FROM ADBase A

                WHERE A.CLASSIFICACAO IN (
                    'DENTRO_ESTADO',
                    'FORA_ESTADO'
                )
            )

            WHERE RN_AD = 1
        ),


        /* =====================================================
           VALIDAÇÃO DO CST

           OUTROS_CFOPS:
               mantém sempre.

           DENTRO/FORA:

           - Se não existe nenhum cenário na AD:
             mantém.

           - Se existe AD:
             basta existir PELO MENOS UM cenário atual
             com CST igual ao CST da regra candidata.
           ===================================================== */
        UltimaRegraNCM AS (
            SELECT
                U.CODEMP,
                U.CPFCNPJORIG,
                U.UFORIG,
                U.CBENEFUF,
                U.CSTCSOSN,
                U.CFOP,
                U.NCM_FORMATADO,
                U.INDOPINTEST,
                U.CLASSIFICACAO,
                U.SIMPLES,
                U.DATA

            FROM RegraRecenteTTKPITI U

            WHERE

                /* =============================================
                   OUTROS CFOPs
                   ============================================= */
                U.CLASSIFICACAO = 'OUTROS_CFOPS'


                OR


                /* =============================================
                   SEM NCM
                   ============================================= */
                U.NCM_FORMATADO IS NULL


                OR


                /* =============================================
                   NÃO EXISTE NENHUMA REGRA NA AD
                   PARA ESSE CNPJ + NCM + CLASSIFICAÇÃO

                   Nesse caso mantém a TTKPITI.
                   ============================================= */
                NOT EXISTS (
                    SELECT 1

                    FROM ADCenariosAtuais A

                    WHERE A.CPFCNPJORIG =
                          U.CPFCNPJORIG

                      AND A.NCM_FORMATADO =
                          U.NCM_FORMATADO

                      AND A.CLASSIFICACAO =
                          U.CLASSIFICACAO
                )


                OR


                /* =============================================
                   EXISTE PELO MENOS UM CENÁRIO ATUAL
                   COM O MESMO CST.

                   Exemplo:

                   INDFINAL 0 -> CST 20
                   INDFINAL 1 -> CST 00

                   Para regra CST 20:
                   EXISTE -> mantém.

                   Para regra CST 00:
                   EXISTE -> mantém.
                   ============================================= */
                EXISTS (
                    SELECT 1

                    FROM ADCenariosAtuais A

                    WHERE A.CPFCNPJORIG =
                          U.CPFCNPJORIG

                      AND A.NCM_FORMATADO =
                          U.NCM_FORMATADO

                      AND A.CLASSIFICACAO =
                          U.CLASSIFICACAO

                      AND LPAD(
                              TRIM(
                                  TO_CHAR(
                                      A.CSTCSOSN
                                  )
                              ),
                              2,
                              '0'
                          )
                          =
                          LPAD(
                              TRIM(
                                  TO_CHAR(
                                      U.CSTCSOSN
                                  )
                              ),
                              2,
                              '0'
                          )
                )
        ),


        /* =====================================================
           CONTA cBENEF SOMENTE DEPOIS DA VALIDAÇÃO
           ===================================================== */
        AnaliseCBenef AS (
            SELECT
                CODEMP,
                UFORIG,
                CSTCSOSN,
                CFOP,
                INDOPINTEST,
                SIMPLES,

                COUNT(
                    DISTINCT CBENEFUF
                ) AS QTD_CBENEF

            FROM UltimaRegraNCM

            GROUP BY
                CODEMP,
                UFORIG,
                CSTCSOSN,
                CFOP,
                INDOPINTEST,
                SIMPLES
        ),


        BaseDetalhada AS (
            SELECT
                U.CODEMP,
                U.CPFCNPJORIG,
                U.UFORIG,
                U.CBENEFUF,
                U.CSTCSOSN,
                U.CFOP,
                U.NCM_FORMATADO,
                U.INDOPINTEST,
                U.CLASSIFICACAO,
                U.SIMPLES,

                CASE
                    WHEN A.QTD_CBENEF > 1
                    THEN 'S'
                    ELSE 'N'
                END AS USA_NCM

            FROM UltimaRegraNCM U

            JOIN AnaliseCBenef A
              ON A.CODEMP =
                 U.CODEMP

             AND A.UFORIG =
                 U.UFORIG

             AND A.CSTCSOSN =
                 U.CSTCSOSN

             AND A.CFOP =
                 U.CFOP

             AND A.INDOPINTEST =
                 U.INDOPINTEST

             AND NVL(
                     A.SIMPLES,
                     'X'
                 )
                 =
                 NVL(
                     U.SIMPLES,
                     'X'
                 )
        ),


        Base AS (
            SELECT DISTINCT
                CODEMP,
                UFORIG,
                CBENEFUF,
                CSTCSOSN,
                CFOP,
                INDOPINTEST,
                SIMPLES,
                USA_NCM

            FROM BaseDetalhada
        ),


        Analise AS (
            SELECT
                CODEMP,
                UFORIG,
                CBENEFUF,
                INDOPINTEST,
                SIMPLES,

                COUNT(DISTINCT CFOP)
                    AS QTD_CFOP,

                COUNT(DISTINCT CSTCSOSN)
                    AS QTD_CST,

                MAX(
                    CASE
                        WHEN USA_NCM = 'S'
                        THEN 1
                        ELSE 0
                    END
                ) AS TEM_REGRA_NCM

            FROM Base

            GROUP BY
                CODEMP,
                UFORIG,
                CBENEFUF,
                INDOPINTEST,
                SIMPLES
        ),


        RegrasBrutas AS (
            SELECT
                B.CODEMP,
                B.UFORIG,
                B.CBENEFUF,
                B.CSTCSOSN,
                B.INDOPINTEST,
                B.SIMPLES,

                B.CFOP AS CFOP_ORIGEM,


                CASE

                    WHEN B.USA_NCM = 'S'
                    THEN B.CFOP

                    WHEN A.TEM_REGRA_NCM = 1
                    THEN B.CFOP

                    WHEN A.QTD_CFOP > 1
                     AND A.QTD_CST = 1
                    THEN NULL

                    ELSE
                        B.CFOP

                END AS CFOP_REGRA,


                CASE

                    WHEN B.USA_NCM = 'S'
                    THEN 'CST_CFOP_NCM'

                    WHEN A.TEM_REGRA_NCM = 1
                    THEN 'CST_CFOP'

                    WHEN A.QTD_CFOP > 1
                     AND A.QTD_CST = 1
                    THEN 'CST'

                    ELSE
                        'CST_CFOP'

                END AS TIPO_REGRA

            FROM Base B

            JOIN Analise A
              ON A.CODEMP =
                 B.CODEMP

             AND A.UFORIG =
                 B.UFORIG

             AND A.CBENEFUF =
                 B.CBENEFUF

             AND A.INDOPINTEST =
                 B.INDOPINTEST

             AND NVL(
                     A.SIMPLES,
                     'X'
                 )
                 =
                 NVL(
                     B.SIMPLES,
                     'X'
                 )
        ),


        RegrasNumeradas AS (
            SELECT
                R.*,

                ROW_NUMBER() OVER (
                    PARTITION BY
                        CODEMP,
                        UFORIG,
                        CBENEFUF,
                        CSTCSOSN,
                        INDOPINTEST,
                        SIMPLES,
                        CFOP_REGRA,
                        TIPO_REGRA

                    ORDER BY
                        CFOP_ORIGEM
                ) AS RN_REGRA

            FROM RegrasBrutas R
        )


        SELECT
            CODEMP,
            UFORIG,
            CBENEFUF,
            CSTCSOSN,
            INDOPINTEST,
            SIMPLES,
            CFOP_REGRA,
            TIPO_REGRA

        FROM RegrasNumeradas

        WHERE RN_REGRA = 1

        ORDER BY
            UFORIG,
            CBENEFUF,
            CSTCSOSN,
            INDOPINTEST,
            CFOP_REGRA

    )
    LOOP


        V_NUMBEN := V_NUMBEN + 1;

        V_JSON      := NULL;
        V_EXPRESSAO := NULL;
        V_QTD_NCM   := 0;


        /* =====================================================
           SOMENTE CST
           ===================================================== */
        IF R.TIPO_REGRA = 'CST' THEN

            V_JSON := NULL;


        /* =====================================================
           CST + CFOP
           ===================================================== */
        ELSIF R.TIPO_REGRA = 'CST_CFOP' THEN

            DBMS_LOB.CREATETEMPORARY(
                V_JSON,
                TRUE
            );

            APPEND_TEXT(
                V_JSON,

                '{'
                || '"id":"br.com.sankhya.mgeliv.cad.cadastrobeneficios1",'
                || '"active":0,'
                || '"filter":['
                || '{'
                || '"active":true,'
                || '"name":"'
                || R.CFOP_REGRA
                || '",'
                || '"assistent":{'
                || '"element":['
                || '{'
                || '"elementType":"F",'
                || '"operand":"=",'
                || '"$$hashKey":"object:1173",'
                || '"variable":false,'
                || '"value":'
                || R.CFOP_REGRA
                || ','
                || '"entityName":"ItemNota",'
                || '"fieldName":"CODCFO",'
                || '"description":"Item Nota/Pedido >> CFOP",'
                || '"type":"I",'
                || '"options":{},'
                || '"expression":"ItemNota.CODCFO"'
                || '}'
                || ']'
                || '},'
                || '"expression":{'
                || '"$":"ItemNota.CODCFO = '
                || R.CFOP_REGRA
                || '"'
                || '}'
                || '}'
                || ']'
                || '}'
            );


        /* =====================================================
           CST + CFOP + NCM
           ===================================================== */
        ELSIF R.TIPO_REGRA = 'CST_CFOP_NCM' THEN

            DBMS_LOB.CREATETEMPORARY(
                V_JSON,
                TRUE
            );

            DBMS_LOB.CREATETEMPORARY(
                V_EXPRESSAO,
                TRUE
            );


            APPEND_TEXT(
                V_JSON,

                '{'
                || '"id":"br.com.sankhya.mgeliv.cad.cadastrobeneficios1",'
                || '"active":0,'
                || '"filter":['
                || '{'
                || '"active":true,'
                || '"name":"'
                || R.CFOP_REGRA
                || '",'
                || '"assistent":{'
                || '"element":['


                /* CFOP */
                || '{'
                || '"elementType":"F",'
                || '"operand":"=",'
                || '"$$hashKey":"object:1173",'
                || '"variable":false,'
                || '"value":'
                || R.CFOP_REGRA
                || ','
                || '"entityName":"ItemNota",'
                || '"fieldName":"CODCFO",'
                || '"description":"Item Nota/Pedido >> CFOP",'
                || '"type":"I",'
                || '"options":{},'
                || '"expression":"ItemNota.CODCFO"'
                || '},'


                /* AND */
                || '{'
                || '"elementType":"O",'
                || '"operand":"AND",'
                || '"$$hashKey":"object:756"'
                || '},'
            );


            /* =================================================
               NCMs VÁLIDOS

               REPETE EXATAMENTE A MESMA VALIDAÇÃO.

               Isso evita diferença entre:
               análise da regra
               e JSON final.
               ================================================= */
            FOR N IN (

                WITH TTKBaseNCM AS (
                    SELECT
                        LPAD(
                            REGEXP_REPLACE(
                                TRIM(
                                    TO_CHAR(
                                        PITI.CPFCNPJORIG
                                    )
                                ),
                                '[^0-9]',
                                ''
                            ),
                            14,
                            '0'
                        ) AS CPFCNPJORIG,

                        PITI.CBENEFUF,
                        PITI.CSTCSOSN,
                        PITI.CFOP,
                        PITI.DATA,
                        PITI.ROWID AS RID,

                        LPAD(
                            REGEXP_REPLACE(
                                TRIM(
                                    CAST(
                                        PITI.NCM
                                        AS VARCHAR2(30)
                                    )
                                ),
                                '[^0-9]',
                                ''
                            ),
                            8,
                            '0'
                        ) AS NCM_FORMATADO,


                        CASE

                            WHEN TRIM(TO_CHAR(PITI.CFOP)) IN (
                                '5101',
                                '5102',
                                '5401',
                                '5402',
                                '5403',
                                '5404',
                                '5405',
                                '5409',
                                '5651',
                                '5652',
                                '5653',
                                '5654',
                                '5655',
                                '5656'
                            )
                            THEN 'DENTRO_ESTADO'


                            WHEN TRIM(TO_CHAR(PITI.CFOP)) IN (
                                '6101',
                                '6102',
                                '6103',
                                '6104',
                                '6105',
                                '6107',
                                '6108',
                                '6401',
                                '6402',
                                '6403',
                                '6404',
                                '6405',
                                '6651',
                                '6652',
                                '6653',
                                '6654',
                                '6655',
                                '6656'
                            )
                            THEN 'FORA_ESTADO'


                            ELSE
                                'OUTROS_CFOPS'

                        END AS CLASSIFICACAO

                    FROM TTKPITI PITI

                    JOIN TSIEMP EMP
                      ON LPAD(
                             REGEXP_REPLACE(
                                 TRIM(TO_CHAR(EMP.CGC)),
                                 '[^0-9]',
                                 ''
                             ),
                             14,
                             '0'
                         )
                       =
                         LPAD(
                             REGEXP_REPLACE(
                                 TRIM(
                                     TO_CHAR(
                                         PITI.CPFCNPJORIG
                                     )
                                 ),
                                 '[^0-9]',
                                 ''
                             ),
                             14,
                             '0'
                         )

                    WHERE EMP.CODEMP =
                          R.CODEMP

                      AND PITI.CFOP =
                          R.CFOP_REGRA

                      AND LPAD(
                              TRIM(
                                  TO_CHAR(
                                      PITI.CSTCSOSN
                                  )
                              ),
                              2,
                              '0'
                          )
                          =
                          LPAD(
                              TRIM(
                                  TO_CHAR(
                                      R.CSTCSOSN
                                  )
                              ),
                              2,
                              '0'
                          )

                      AND PITI.NCM IS NOT NULL

                      AND PITI.CBENEFUF IS NOT NULL

                      AND PITI.CBENEFUF <>
                          'SEM CBENEF'
                ),


                MovNCM AS (
                    SELECT
                        B.*,

                        ROW_NUMBER() OVER (
                            PARTITION BY
                                B.CPFCNPJORIG,
                                B.NCM_FORMATADO,
                                B.CFOP,
                                B.CSTCSOSN

                            ORDER BY
                                B.DATA DESC,
                                B.RID DESC
                        ) AS RN

                    FROM TTKBaseNCM B
                ),


                RegraNCMRecente AS (
                    SELECT
                        CPFCNPJORIG,
                        CBENEFUF,
                        CSTCSOSN,
                        CFOP,
                        NCM_FORMATADO,
                        CLASSIFICACAO

                    FROM MovNCM

                    WHERE RN = 1
                ),


                /* =============================================
                   AD
                   ============================================= */
                ADBaseNCM AS (
                    SELECT
                        LPAD(
                            REGEXP_REPLACE(
                                TRIM(
                                    TO_CHAR(
                                        AD.CPFCNPJORIG
                                    )
                                ),
                                '[^0-9]',
                                ''
                            ),
                            14,
                            '0'
                        ) AS CPFCNPJORIG,

                        LPAD(
                            REGEXP_REPLACE(
                                TRIM(
                                    CAST(
                                        AD.NCM
                                        AS VARCHAR2(30)
                                    )
                                ),
                                '[^0-9]',
                                ''
                            ),
                            8,
                            '0'
                        ) AS NCM_FORMATADO,

                        AD.CSTCSOSN,

                        AD.CFOP,

                        AD.INDFINAL,

                        AD.UFDEST_REGRA,

                        AD.DATA,

                        AD.CHAVE,

                        AD.SEQUENCIA,


                        CASE

                            WHEN TRIM(TO_CHAR(AD.CFOP)) IN (
                                '5101',
                                '5102',
                                '5401',
                                '5402',
                                '5403',
                                '5404',
                                '5405',
                                '5409',
                                '5651',
                                '5652',
                                '5653',
                                '5654',
                                '5655',
                                '5656'
                            )
                            THEN 'DENTRO_ESTADO'


                            WHEN TRIM(TO_CHAR(AD.CFOP)) IN (
                                '6101',
                                '6102',
                                '6103',
                                '6104',
                                '6105',
                                '6107',
                                '6108',
                                '6401',
                                '6402',
                                '6403',
                                '6404',
                                '6405',
                                '6651',
                                '6652',
                                '6653',
                                '6654',
                                '6655',
                                '6656'
                            )
                            THEN 'FORA_ESTADO'


                            ELSE
                                'OUTROS_CFOPS'

                        END AS CLASSIFICACAO

                    FROM AD_TTKPITI AD

                    WHERE AD.NCM IS NOT NULL

                      AND AD.CSTCSOSN IS NOT NULL
                ),


                /* =============================================
                   ÚLTIMA REGRA POR CENÁRIO
                   ============================================= */
                ADCenariosAtuaisNCM AS (
                    SELECT
                        CPFCNPJORIG,
                        NCM_FORMATADO,
                        CLASSIFICACAO,
                        UFDEST_REGRA,
                        INDFINAL,
                        CSTCSOSN

                    FROM (
                        SELECT
                            A.*,

                            ROW_NUMBER() OVER (
                                PARTITION BY
                                    A.CPFCNPJORIG,
                                    A.NCM_FORMATADO,
                                    A.CLASSIFICACAO,
                                    A.UFDEST_REGRA,
                                    A.INDFINAL

                                ORDER BY
                                    A.DATA DESC,
                                    A.CHAVE DESC,
                                    A.SEQUENCIA DESC
                            ) AS RN_AD

                        FROM ADBaseNCM A

                        WHERE A.CLASSIFICACAO IN (
                            'DENTRO_ESTADO',
                            'FORA_ESTADO'
                        )
                    )

                    WHERE RN_AD = 1
                ),


                /* =============================================
                   NCMs QUE PODEM PARTICIPAR DO FILTRO
                   ============================================= */
                NCMsValidos AS (
                    SELECT DISTINCT
                        T.NCM_FORMATADO

                    FROM RegraNCMRecente T

                    WHERE T.CBENEFUF =
                          R.CBENEFUF


                      AND (

                            /* ===============================
                               OUTROS CFOPS
                               =============================== */
                            T.CLASSIFICACAO =
                            'OUTROS_CFOPS'


                            OR


                            /* ===============================
                               NÃO EXISTE AD PARA O NCM
                               =============================== */
                            NOT EXISTS (
                                SELECT 1

                                FROM ADCenariosAtuaisNCM A

                                WHERE
                                    A.CPFCNPJORIG =
                                    T.CPFCNPJORIG

                                AND A.NCM_FORMATADO =
                                    T.NCM_FORMATADO

                                AND A.CLASSIFICACAO =
                                    T.CLASSIFICACAO
                            )


                            OR


                            /* ===============================
                               EXISTE PELO MENOS UM CENÁRIO
                               ATUAL COM O CST DA REGRA
                               =============================== */
                            EXISTS (
                                SELECT 1

                                FROM ADCenariosAtuaisNCM A

                                WHERE
                                    A.CPFCNPJORIG =
                                    T.CPFCNPJORIG

                                AND A.NCM_FORMATADO =
                                    T.NCM_FORMATADO

                                AND A.CLASSIFICACAO =
                                    T.CLASSIFICACAO

                                AND LPAD(
                                        TRIM(
                                            TO_CHAR(
                                                A.CSTCSOSN
                                            )
                                        ),
                                        2,
                                        '0'
                                    )
                                    =
                                    LPAD(
                                        TRIM(
                                            TO_CHAR(
                                                T.CSTCSOSN
                                            )
                                        ),
                                        2,
                                        '0'
                                    )
                            )
                          )
                )


                SELECT
                    NCM_FORMATADO,

                    ROW_NUMBER() OVER (
                        ORDER BY NCM_FORMATADO
                    ) AS RN_NCM,

                    COUNT(*) OVER ()
                        AS QTD_NCM

                FROM NCMsValidos

                ORDER BY
                    NCM_FORMATADO

            )
            LOOP


                V_QTD_NCM :=
                    N.QTD_NCM;


                /* =================================================
                   OR
                   ================================================= */
                IF N.RN_NCM > 1 THEN

                    APPEND_TEXT(
                        V_JSON,

                        ',{'
                        || '"elementType":"O",'
                        || '"operand":"OR",'
                        || '"$$hashKey":"object:'
                        || TO_CHAR(
                               8000
                               + (N.RN_NCM * 2)
                               - 1
                           )
                        || '"'
                        || '},'
                    );

                END IF;


                /* =================================================
                   ELEMENTO NCM
                   ================================================= */
                APPEND_TEXT(
                    V_JSON,

                    '{'
                    || '"elementType":"F",'
                    || '"operand":"=",'
                    || '"$$hashKey":"object:'
                    || TO_CHAR(
                           8000
                           + (N.RN_NCM * 2)
                       )
                    || '",'
                    || '"variable":false,'
                    || '"value":"'
                    || N.NCM_FORMATADO
                    || '",'
                    || '"entityName":"Produto",'
                    || '"fieldName":"NCM",'
                    || '"description":"Item Nota/Pedido >> Produto >> NCM",'
                    || '"type":"S",'
                    || '"options":{},'
                    || '"expression":"Produto->NCM",'
                    || '"targetEntityName":"Ncm"'
                );


                /* =================================================
                   ABRE PARÊNTESES
                   ================================================= */
                IF N.QTD_NCM > 1
                   AND N.RN_NCM = 1
                THEN

                    APPEND_TEXT(
                        V_JSON,
                        ',"parentheses":{"open":1}'
                    );

                END IF;


                /* =================================================
                   FECHA PARÊNTESES
                   ================================================= */
                IF N.QTD_NCM > 1
                   AND N.RN_NCM =
                       N.QTD_NCM
                THEN

                    APPEND_TEXT(
                        V_JSON,
                        ',"parentheses":{"close":1}'
                    );

                END IF;


                APPEND_TEXT(
                    V_JSON,
                    '}'
                );


                /* =================================================
                   EXPRESSÃO
                   ================================================= */
                IF N.RN_NCM = 1
                   AND N.QTD_NCM > 1
                THEN

                    APPEND_TEXT(
                        V_EXPRESSAO,
                        '('
                    );

                END IF;


                IF N.RN_NCM > 1 THEN

                    APPEND_TEXT(
                        V_EXPRESSAO,
                        ' OR '
                    );

                END IF;


                APPEND_TEXT(
                    V_EXPRESSAO,

                    'Produto->NCM = '''
                    || N.NCM_FORMATADO
                    || ''''
                );


                IF N.QTD_NCM > 1
                   AND N.RN_NCM =
                       N.QTD_NCM
                THEN

                    APPEND_TEXT(
                        V_EXPRESSAO,
                        ')'
                    );

                END IF;

            END LOOP;


            /* =================================================
               NÃO ENCONTROU NCM VÁLIDO
               ================================================= */
            IF V_QTD_NCM = 0 THEN

                RAISE_APPLICATION_ERROR(
                    -20001,

                    'Nenhum NCM válido para '
                    || 'CODEMP='
                    || R.CODEMP

                    || ' | CFOP='
                    || R.CFOP_REGRA

                    || ' | CST='
                    || R.CSTCSOSN

                    || ' | CBENEF='
                    || R.CBENEFUF
                );

            END IF;


            /* =================================================
               EXPRESSÃO
               ================================================= */
            APPEND_TEXT(
                V_JSON,

                ']'
                || '},'
                || '"expression":{'
                || '"$":"ItemNota.CODCFO = '
                || R.CFOP_REGRA
                || ' AND '
            );


            APPEND_CLOB(
                V_JSON,
                V_EXPRESSAO
            );


            /* =================================================
               FECHAMENTO JSON
               ================================================= */
            APPEND_TEXT(
                V_JSON,

                '"'
                || '}'
                || '}'
                || ']'
                || '}'
            );

        END IF;


        /* =====================================================
           VALIDA O JSON
           ===================================================== */
        IF V_JSON IS NOT NULL THEN

            SELECT
                CASE
                    WHEN V_JSON IS JSON
                    THEN 1
                    ELSE 0
                END
            INTO V_JSON_OK
            FROM DUAL;


            IF V_JSON_OK = 0 THEN

                RAISE_APPLICATION_ERROR(
                    -20002,

                    'JSON inválido: '
                    || 'CODEMP='
                    || R.CODEMP

                    || ' | CFOP='
                    || NVL(
                           TO_CHAR(
                               R.CFOP_REGRA
                           ),
                           'SEM CFOP'
                       )

                    || ' | CST='
                    || R.CSTCSOSN

                    || ' | CBENEF='
                    || R.CBENEFUF
                );

            END IF;

        END IF;


        /* =====================================================
           INSERT
           ===================================================== */
        INSERT INTO TGFBEN (
            NUMBEN,
            CODEMP,
            CODBENEFNAUF,
            DESCRBEN,
            CODTRIB,
            INDOPINTEST,
            INDSN,
            FILPERSONALIZADO
        )
        VALUES (
            V_NUMBEN,

            R.CODEMP,

            R.CBENEFUF,

            SUBSTR(
                CASE

                    WHEN R.TIPO_REGRA = 'CST'
                    THEN
                        'CST '
                        || R.CSTCSOSN
                        || ' '
                        || R.CBENEFUF

                    ELSE
                        'CFOP '
                        || R.CFOP_REGRA
                        || ' CST '
                        || R.CSTCSOSN

                END,
                1,
                20
            ),

            R.CSTCSOSN,

            R.INDOPINTEST,

            R.SIMPLES,

            V_JSON
        );


        /* =====================================================
           LIBERA CLOBS
           ===================================================== */
        IF V_JSON IS NOT NULL
           AND DBMS_LOB.ISTEMPORARY(
                   V_JSON
               ) = 1
        THEN

            DBMS_LOB.FREETEMPORARY(
                V_JSON
            );

        END IF;


        IF V_EXPRESSAO IS NOT NULL
           AND DBMS_LOB.ISTEMPORARY(
                   V_EXPRESSAO
               ) = 1
        THEN

            DBMS_LOB.FREETEMPORARY(
                V_EXPRESSAO
            );

        END IF;

    END LOOP;


    /*
       SEM COMMIT.

       VALIDE PRIMEIRO.

       COMMIT;

       OU:

       ROLLBACK;
    */

END;
/