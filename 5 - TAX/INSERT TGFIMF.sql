/* =====================================================================
   INSERT NA TGFIMF - IMPOSTOS RETIDOS NA FONTE (NF-e / retTrib)
   VERSÃO OTIMIZADA - PROCESSA EM LOTES COM COMMIT A CADA LOTE

   CODIMP  IMPOSTO  BASE (XML)    VALOR (XML)
   ------  -------  ------------  -----------
     2     PIS      vBCIRRF       vRetPIS
     3     COFINS   vBCIRRF       vRetCOFINS
     4     CSLL     vBCIRRF       vRetCSLL
     6     INSS     vBCRetPrev    vRetPrev
     7     IRRF     vBCIRRF       vIRRF

   O que foi otimizado em relação à versão anterior:
   1. Pré-filtro barato: só abre o XML das notas que têm a tag <retTrib>
      no texto e que têm título a receber (TGFFIN.RECDESP = 1).
   2. O XML de cada nota é lido UMA vez (antes, o UNION ALL com 5 blocos
      podia fazer o Oracle ler o XML 5 vezes).
   3. A TGFFIN é lida só para as notas do lote, e não a tabela inteira.
   4. Lotes de V_TAM_LOTE notas com COMMIT por lote: evita estouro de
      UNDO/tempo e, se der erro, o que já foi gravado fica salvo.
   5. Pode rodar de novo quantas vezes quiser: o NOT EXISTS não duplica.

   Como usar:
   - Teste primeiro: V_NUNOTA_TESTE := 21408 e V_SIMULAR := TRUE
     (calcula, mostra quantas linhas iria inserir e faz ROLLBACK).
   - Depois: V_SIMULAR := FALSE para gravar de verdade.
   - Por fim: V_NUNOTA_TESTE := NULL para rodar em todas as notas.
   - Ative a saída (DBMS_OUTPUT / "Enable DBMS Output") para ver o log.
   ===================================================================== */

DECLARE
    -- ===== PARÂMETROS =====
    V_NUNOTA_TESTE  NUMBER  := 21408;   -- NULL = todas as notas
    V_SIMULAR       BOOLEAN := TRUE;    -- TRUE = faz ROLLBACK no fim de cada lote
    V_TAM_LOTE      PLS_INTEGER := 500; -- notas por lote

    -- ===== CONTROLE =====
    TYPE T_NUMEROS IS TABLE OF NUMBER;
    V_TODAS     T_NUMEROS;
    V_LOTE      SYS.ODCINUMBERLIST := SYS.ODCINUMBERLIST();
    V_INICIO    PLS_INTEGER;
    V_FIM       PLS_INTEGER;
    V_QTD_LOTE  PLS_INTEGER;
    V_TOTAL     NUMBER := 0;
    V_NUM_LOTE  PLS_INTEGER := 0;
BEGIN
    /* 1) Lista das notas candidatas (sem abrir o XML) */
    SELECT C.NUNOTA
    BULK COLLECT INTO V_TODAS
    FROM TGFCAB C
    JOIN TGFNFE N
        ON N.CHAVENFE = C.CHAVENFE
    WHERE C.TIPMOV = 'V'
      AND C.CODTIPOPER <> 1106
      AND (V_NUNOTA_TESTE IS NULL OR C.NUNOTA = V_NUNOTA_TESTE)
      AND INSTR(N.XML, 'retTrib') > 0
      AND EXISTS (SELECT 1
                  FROM TGFFIN F
                  WHERE F.NUNOTA  = C.NUNOTA
                    AND F.RECDESP = 1)
    ORDER BY C.NUNOTA;

    DBMS_OUTPUT.PUT_LINE('Notas candidatas: ' || V_TODAS.COUNT);

    /* 2) Processa em lotes */
    V_INICIO := 1;
    WHILE V_INICIO <= V_TODAS.COUNT LOOP
        V_FIM      := LEAST(V_INICIO + V_TAM_LOTE - 1, V_TODAS.COUNT);
        V_NUM_LOTE := V_NUM_LOTE + 1;

        V_LOTE.DELETE;
        V_LOTE.EXTEND(V_FIM - V_INICIO + 1);
        FOR I IN V_INICIO .. V_FIM LOOP
            V_LOTE(I - V_INICIO + 1) := V_TODAS(I);
        END LOOP;

        BEGIN
            INSERT INTO TGFIMF (NUFIN, CODIMP, TIPIMP, BASE, ALIQUOTA, VALOR)
            WITH NOTAS_LOTE AS (
                SELECT COLUMN_VALUE AS NUNOTA
                FROM TABLE(V_LOTE)
            ),
            RETENCOES_NOTA AS (
                SELECT /*+ MATERIALIZE */
                    C.NUNOTA AS NOTA,
                    TO_NUMBER(XT.VBCIRRF,    '9999999999990D99', 'NLS_NUMERIC_CHARACTERS=.,') AS BC_IRRF,
                    TO_NUMBER(XT.VIRRF,      '9999999999990D99', 'NLS_NUMERIC_CHARACTERS=.,') AS VL_IRRF,
                    TO_NUMBER(XT.VRETPIS,    '9999999999990D99', 'NLS_NUMERIC_CHARACTERS=.,') AS VL_PIS,
                    TO_NUMBER(XT.VRETCOFINS, '9999999999990D99', 'NLS_NUMERIC_CHARACTERS=.,') AS VL_COFINS,
                    TO_NUMBER(XT.VRETCSLL,   '9999999999990D99', 'NLS_NUMERIC_CHARACTERS=.,') AS VL_CSLL,
                    TO_NUMBER(XT.VBCRETPREV, '9999999999990D99', 'NLS_NUMERIC_CHARACTERS=.,') AS BC_INSS,
                    TO_NUMBER(XT.VRETPREV,   '9999999999990D99', 'NLS_NUMERIC_CHARACTERS=.,') AS VL_INSS
                FROM NOTAS_LOTE L
                JOIN TGFCAB C
                    ON C.NUNOTA = L.NUNOTA
                JOIN TGFNFE N
                    ON N.CHAVENFE = C.CHAVENFE
                CROSS JOIN XMLTABLE(
                    XMLNAMESPACES(DEFAULT 'http://www.portalfiscal.inf.br/nfe'),
                    '(/nfeProc/NFe/infNFe/total | /NFe/infNFe/total)'
                    PASSING XMLTYPE(N.XML)
                    COLUMNS
                        VBCIRRF     VARCHAR2(30) PATH 'retTrib/vBCIRRF',
                        VIRRF       VARCHAR2(30) PATH 'retTrib/vIRRF',
                        VRETPIS     VARCHAR2(30) PATH 'retTrib/vRetPIS',
                        VRETCOFINS  VARCHAR2(30) PATH 'retTrib/vRetCOFINS',
                        VRETCSLL    VARCHAR2(30) PATH 'retTrib/vRetCSLL',
                        VBCRETPREV  VARCHAR2(30) PATH 'retTrib/vBCRetPrev',
                        VRETPREV    VARCHAR2(30) PATH 'retTrib/vRetPrev'
                ) XT
                WHERE XT.VBCIRRF IS NOT NULL
                   OR XT.VBCRETPREV IS NOT NULL
            ),
            LISTA_IMPOSTOS AS (
                SELECT 2 AS CODIMP FROM DUAL UNION ALL
                SELECT 3 FROM DUAL UNION ALL
                SELECT 4 FROM DUAL UNION ALL
                SELECT 6 FROM DUAL UNION ALL
                SELECT 7 FROM DUAL
            ),
            IMPOSTOS_NOTA AS (
                -- Uma leitura da nota, "abrindo" em uma linha por imposto
                SELECT
                    R.NOTA,
                    T.CODIMP,
                    CASE T.CODIMP WHEN 6 THEN R.BC_INSS ELSE R.BC_IRRF END AS BASE_TOTAL,
                    CASE T.CODIMP
                        WHEN 2 THEN R.VL_PIS
                        WHEN 3 THEN R.VL_COFINS
                        WHEN 4 THEN R.VL_CSLL
                        WHEN 6 THEN R.VL_INSS
                        WHEN 7 THEN R.VL_IRRF
                    END AS VALOR_TOTAL
                FROM RETENCOES_NOTA R
                CROSS JOIN LISTA_IMPOSTOS T
            ),
            IMPOSTOS_VALIDOS AS (
                SELECT
                    I.NOTA,
                    I.CODIMP,
                    I.BASE_TOTAL,
                    I.VALOR_TOTAL,
                    ROUND((I.VALOR_TOTAL / I.BASE_TOTAL) * 100, 2) AS ALIQUOTA
                FROM IMPOSTOS_NOTA I
                WHERE NVL(I.BASE_TOTAL, 0)  <> 0
                  AND NVL(I.VALOR_TOTAL, 0) <> 0
            ),
            FINANCEIRO AS (
                SELECT
                    FIN.NUNOTA,
                    FIN.NUFIN,
                    COUNT(*)     OVER (PARTITION BY FIN.NUNOTA)                    AS QTD_NUFIN,
                    ROW_NUMBER() OVER (PARTITION BY FIN.NUNOTA ORDER BY FIN.NUFIN) AS SEQ_NUFIN
                FROM NOTAS_LOTE L
                JOIN TGFFIN FIN
                    ON FIN.NUNOTA = L.NUNOTA
                WHERE FIN.RECDESP = 1
            ),
            RATEIO AS (
                SELECT
                    F.NUFIN,
                    I.CODIMP,
                    I.ALIQUOTA,
                    CASE
                        WHEN F.SEQ_NUFIN < F.QTD_NUFIN
                            THEN ROUND(I.BASE_TOTAL / F.QTD_NUFIN, 2)
                        ELSE I.BASE_TOTAL - ROUND(I.BASE_TOTAL / F.QTD_NUFIN, 2) * (F.QTD_NUFIN - 1)
                    END AS BASE_RATEADA,
                    CASE
                        WHEN F.SEQ_NUFIN < F.QTD_NUFIN
                            THEN ROUND(I.VALOR_TOTAL / F.QTD_NUFIN, 2)
                        ELSE I.VALOR_TOTAL - ROUND(I.VALOR_TOTAL / F.QTD_NUFIN, 2) * (F.QTD_NUFIN - 1)
                    END AS VALOR_RATEADO
                FROM IMPOSTOS_VALIDOS I
                JOIN FINANCEIRO F
                    ON F.NUNOTA = I.NOTA
            )
            SELECT
                X.NUFIN,
                X.CODIMP,
                0,
                X.BASE_RATEADA,
                X.ALIQUOTA,
                X.VALOR_RATEADO
            FROM RATEIO X
            WHERE NVL(X.BASE_RATEADA, 0)  <> 0
              AND NVL(X.VALOR_RATEADO, 0) <> 0
              AND NVL(X.ALIQUOTA, 0)      <> 0
              AND NOT EXISTS (
                    SELECT 1
                    FROM TGFIMF IMF
                    WHERE IMF.NUFIN  = X.NUFIN
                      AND IMF.CODIMP = X.CODIMP
                      AND IMF.TIPIMP = 0
              );

            V_QTD_LOTE := SQL%ROWCOUNT;
            V_TOTAL    := V_TOTAL + V_QTD_LOTE;

            IF V_SIMULAR THEN
                ROLLBACK;
            ELSE
                COMMIT;
            END IF;

            DBMS_OUTPUT.PUT_LINE(
                'Lote ' || V_NUM_LOTE ||
                ' (NUNOTA ' || V_TODAS(V_INICIO) || ' a ' || V_TODAS(V_FIM) || '): ' ||
                V_QTD_LOTE || ' linha(s)' ||
                CASE WHEN V_SIMULAR THEN ' [SIMULAÇÃO - nada gravado]' END
            );

        EXCEPTION
            WHEN OTHERS THEN
                ROLLBACK;
                DBMS_OUTPUT.PUT_LINE(
                    'ERRO no lote ' || V_NUM_LOTE ||
                    ' (NUNOTA ' || V_TODAS(V_INICIO) || ' a ' || V_TODAS(V_FIM) || '): ' ||
                    SQLERRM
                );
                RAISE;  -- para aqui; os lotes anteriores já estão gravados
        END;

        V_INICIO := V_FIM + 1;
    END LOOP;

    DBMS_OUTPUT.PUT_LINE(
        'Total: ' || V_TOTAL || ' linha(s) ' ||
        CASE WHEN V_SIMULAR THEN 'seriam inseridas (simulação).' ELSE 'inseridas.' END
    );
END;
/