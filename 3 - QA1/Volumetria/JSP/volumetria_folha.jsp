<%@ page language="java" contentType="text/html; charset=ISO-8859-1" pageEncoding="UTF-8" isELIgnored ="false"%>
<!DOCTYPE html PUBLIC "-//W3C//DTD HTML 4.01 Transitional//EN" "http://www.w3.org/TR/html4/loose.dtd">
<%@ page import="java.util.*" %>
<%@ taglib uri="http://java.sun.com/jstl/core_rt" prefix="c" %>
<%@ taglib prefix="snk" uri="/WEB-INF/tld/sankhyaUtil.tld" %>
<%@ taglib uri="http://java.sun.com/jsp/jstl/functions" prefix="fn" %>
<html lang="pt-BR">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Volumetria - Deploy Agent</title>
    <link rel="stylesheet" type="text/css" href="${BASE_FOLDER}/styles.css">
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
    <link href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.0.0/css/all.min.css" rel="stylesheet">
    <snk:load/> <!-- essa tag deve ficar nesta posição -->

    <!-- abrir nivel Quantidade De Funcionários Ativos -->
    <script type='text/javascript'>
        function abrirID_214(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt214', params);
           }
    </script>

    <!-- abrir nivel Funcionários Afastados -->
    <script type='text/javascript'>
        function abrirID_215(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt215', params);
           }
    </script>

    <!-- abrir nivel Dependentes Duplicados -->
    <script type='text/javascript'>
        function abrirID_217(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt5rf', params);
           }
    </script>

    <!-- abrir nivel Dependentes sem CPF -->
    <script type='text/javascript'>
        function abrirID_218(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt5uh', params);
           }
    </script>

    <!-- abrir nivel Funcionarios Duplicados -->
    <script type='text/javascript'>
        function abrirID_219(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt5wl', params);
           }
    </script>

    <!-- abrir nivel Funcionarios Duplicados sem Folha -->
    <script type='text/javascript'>
        function abrirID_220(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt5zv', params);
           }
    </script>

    <!-- abrir nivel Vinculo Vazio -->
    <script type='text/javascript'>
        function abrirID_221(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt514', params);
           }
    </script>

    <!-- abrir nivel Salario Base Vazio -->
    <script type='text/javascript'>
        function abrirID_222(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt55j', params);
           }
    </script>

        <!-- abrir nivel Salario Historico x Salario Atual -->
    <script type='text/javascript'>
        function abrirID_223(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt599', params);
           }
    </script>

    <!-- abrir nivel Sem Linhas na TFPFER -->
    <script type='text/javascript'>
        function abrirID_224(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt6du', params);
           }
    </script>

    <!-- abrir nivel Periodo de Ferias Negativo -->
    <script type='text/javascript'>
        function abrirID_225(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt6hi', params);
           }
    </script>

    <!-- abrir Eventos Com Indice em Media como Decimais -->
    <script type='text/javascript'>
        function abrirID_226(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt6j1', params);
           }
    </script>

    <!-- abrir nivel Acumulados que Estão Decimal -->
    <script type='text/javascript'>
        function abrirID_227(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt6nv', params);
           }
    </script>

    <!-- abrir nivel Ocorrencias Sem Dt. Final Preenchida -->
    <script type='text/javascript'>
        function abrirID_228(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt6qi', params);
           }
    </script>

        <!-- abrir nivel Funcionários Ativos Com S2299 -->
    <script type='text/javascript'>
        function abrirID_229(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt229', params);
           }
    </script>

    <!-- abrir nivel Período Aquisitivo De Férias Maior Que 30 Dias -->
    <script type='text/javascript'>
        function abrirID_230(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt230', params);
           }
    </script>

    <!-- abrir nivel Carga Horária Vazia -->
    <script type='text/javascript'>
        function abrirID_231(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt231', params);
           }
    </script>

    <!-- abrir nivel Funcionário Sem Cargo/Função Preenchido -->
    <script type='text/javascript'>
        function abrirID_232(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt232', params);
           }
    </script>

    <!-- abrir nivel Divergência Salário Cadastro X Histórico HFU -->
    <script type='text/javascript'>
        function abrirID_233(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt233', params);
           }
    </script>
    <!-- abrir nivel Vinculo Rubricas eSocial x Sankhya -->
    <script type='text/javascript'>
        function abrirID_235(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt235', params);
           }
    </script>

    <!-- abrir nivel Cadastros -->
    <script type='text/javascript'>
        function abrirID_236(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt236', params);
           }
    </script>

    <!-- abrir nivel Config. Integracao Financeira -->
    <script type='text/javascript'>
        function abrirID_237(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt237', params);
           }
    </script>

    <!-- abrir nivel Eventos Sankhya -->
    <script type='text/javascript'>
        function abrirID_238(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt238', params);
           }
    </script>

    <!-- abrir nivel Colaboradores Encontrados No eSocial Não Estão Na Planilha/Resumo -->
    <script type='text/javascript'>
        function abrirID_239(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt239', params);
           }
    </script>

    <!-- abrir nivel Colaboradores Planilha/Resumo Que Não Foi Encontrado No eSocial -->
    <script type='text/javascript'>
        function abrirID_240(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt240', params);
           }
    </script>

    <!-- abrir nivel Eventos Do Cliente -->
    <script type='text/javascript'>
        function abrirID_241(codUSU){
            var params = {'A_CODUSU' : codUSU};
            openLevel('lvl_admt241', params);
           }
    </script>



</head>
<body>

<snk:query var="verificaTabelasCliente">
    SELECT
        CASE
            WHEN COUNT(DISTINCT OBJECT_NAME) = 2 THEN 1
            ELSE 0
        END AS TEM_TABELAS_CLIENTE
    FROM USER_OBJECTS
    WHERE OBJECT_NAME IN (
        'AD_TTKFUNCLIENT',
        'AD_TTKEVTCLIENT'
    )
      AND OBJECT_TYPE IN ('TABLE', 'VIEW')
</snk:query>

<c:set
    var="temTabelasCliente"
    value="${not empty verificaTabelasCliente.rows and verificaTabelasCliente.rows[0].TEM_TABELAS_CLIENTE == 1}"
/>
     
    <snk:query var="contadores">          
WITH ALL_SELECTS AS (
        SELECT
            1 AS ORDEM,
            'Total XML Processado Esocial' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TTKEVT 
            WHERE TIPO='ESOCIAL' AND STATUS='F'

        UNION ALL
        
        SELECT
            2 AS ORDEM,
            'Rubricas Processadas' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TTKEVT 
            WHERE TIPO='ESOCIAL' AND STATUS='F' AND NOMEARQUIVO LIKE '%s1010%'

        UNION ALL
        
        SELECT
            3 AS ORDEM,
            'Colaboradores Processados' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TTKEVT 
            WHERE TIPO='ESOCIAL' AND STATUS='F' AND NOMEARQUIVO LIKE '%s2200%'

        UNION ALL
        
        SELECT
            4 AS ORDEM,
            'Colaboradores Sem Vínculos Processados' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TTKEVT 
            WHERE TIPO='ESOCIAL' AND STATUS='F' AND NOMEARQUIVO LIKE '%s2300%'

        UNION ALL
        
        SELECT
            5 AS ORDEM,
            'Afastamentos Processados' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TTKEVT 
            WHERE TIPO='ESOCIAL' AND STATUS='F' AND NOMEARQUIVO LIKE '%s2230%'

        UNION ALL
        
        SELECT
            6 AS ORDEM,
            'Remuneração Processada' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TTKEVT 
            WHERE TIPO='ESOCIAL' AND STATUS='F' AND NOMEARQUIVO LIKE '%s1200%'

        UNION ALL
        
        SELECT
            7 AS ORDEM,
            'Pagamento Processados' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TTKEVT 
            WHERE TIPO='ESOCIAL' AND STATUS='F' AND NOMEARQUIVO LIKE '%s1210%'

        UNION ALL
        
        SELECT
            8 AS ORDEM,
            'Reintegração Processadas' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TTKEVT 
            WHERE TIPO='ESOCIAL' AND STATUS='F' AND NOMEARQUIVO LIKE '%s2298%'

        UNION ALL
        
        SELECT
            9 AS ORDEM,
            'Rescisão Processadas' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TTKEVT 
            WHERE TIPO='ESOCIAL' AND STATUS='F' AND NOMEARQUIVO LIKE '%s2299%'

        UNION ALL
        
        SELECT
            10 AS ORDEM, 
            'Acidente Do Trabalho Processado' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TTKEVT 
            WHERE TIPO='ESOCIAL' AND STATUS='F' AND NOMEARQUIVO LIKE '%s2210%'

        UNION ALL
        
        SELECT
            11 AS ORDEM,
            'ASOS Processados' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TTKEVT 
            WHERE TIPO='ESOCIAL' AND STATUS='F' AND NOMEARQUIVO LIKE '%s2220%'

        UNION ALL
        
        SELECT
            12 AS ORDEM,
            'Exames Toxicologicos' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TTKEVT 
            WHERE TIPO='ESOCIAL' AND STATUS='F' AND NOMEARQUIVO LIKE '%s2221%'

        UNION ALL
        
        SELECT
            13 AS ORDEM,
            'Ambientes Processados' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TTKEVT 
            WHERE TIPO='ESOCIAL' AND STATUS='F' AND NOMEARQUIVO LIKE '%s2240%'

        UNION ALL

        SELECT
            14 AS ORDEM,
            'Quantidade De Funcionários Ativos' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TFPFUN 
            WHERE SITUACAO=1

        UNION ALL

        SELECT
            15 AS ORDEM,
            'Quantidade De Funcionários Afastados' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TFPFUN 
            WHERE SITUACAO NOT IN (1,8,0)

        UNION ALL

        SELECT
            16 AS ORDEM, 
            'Salário Base Vazio' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TFPFUN
            WHERE (SALBASE <= 0 OR REMUNBASE <= 0) AND SITUACAO IN (1,5,6)

        UNION ALL

        SELECT
            17 AS ORDEM,
            'Dependente Duplicados' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM (
                SELECT 
                    F.CODEMP, 
                    F.CODFUNC, 
                    F.NOMEFUNC AS NOME_FUNCIONARIO,
                    F.CPF AS CPF_FUNCIONARIO,
                    D.NOMEDEPEND AS NOME_DEPENDENTE,
                    D.CPF AS CPF_DEPENDENTE,
                    F.DTADM, 
                    F.SITUACAO, 
                    F.MATRICULA,
                    D.DTNASC AS DT_NASC_DEPENDENTE
                FROM TFPFUN F
                INNER JOIN TFPDPD D ON F.CODEMP = D.CODEMP AND F.CODFUNC = D.CODFUNC
                WHERE
                    (D.CODEMP, D.CODFUNC, D.CPF) IN (
                        SELECT DX.CODEMP, DX.CODFUNC, DX.CPF
                        FROM TFPDPD DX
                        GROUP BY DX.CODEMP, DX.CODFUNC, DX.CPF
                        HAVING COUNT(*) > 1
                    )
                    OR
                    (D.CODEMP, D.CODFUNC, D.NOMEDEPEND) IN (
                        SELECT DX.CODEMP, DX.CODFUNC, DX.NOMEDEPEND
                        FROM TFPDPD DX
                        GROUP BY DX.CODEMP, DX.CODFUNC, DX.NOMEDEPEND
                        HAVING COUNT(*) > 1
                    )
            )

        UNION ALL

        SELECT
            18 AS ORDEM,
            'Dependente Sem CPF' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM (
                SELECT 
                    F.CODEMP, 
                    F.CODFUNC, 
                    F.NOMEFUNC, 
                    F.CPF AS CPF_FUNCIONARIO,
                    F.SITUACAO,
                    D.SEQUENCIA,
                    D.NOMEDEPEND, 
                    D.DEPENDIRF, 
                    D.DTNASC AS DT_NASC_DEPENDENTE,
                    D.CPF AS CPF_DEPENDENTE
                FROM TFPDPD D
                INNER JOIN TFPFUN F ON D.CODEMP = F.CODEMP AND D.CODFUNC = F.CODFUNC
                WHERE F.SITUACAO IN (1, 5, 6)
                  AND (D.CPF IS NULL OR D.CPF = '' OR D.CPF = '00000000000')
            )

        UNION ALL

        SELECT
            19 AS ORDEM, 
            'Funcionários Duplicados' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TFPFUN
            WHERE CPF IN (
                SELECT CPF 
                FROM TFPFUN 
                WHERE SITUACAO = 1
                GROUP BY CPF 
                HAVING COUNT(CPF) > 1
            )
            AND SITUACAO IN (1,5,6)

        UNION ALL

        SELECT
            20 AS ORDEM,
            'Funcionários Duplicados Que Não Tem Folha' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM (
                SELECT 
                    F.CODEMP, 
                    F.CODFUNC, 
                    F.NOMEFUNC, 
                    F.CPF,
                    F.VINCULO,
                    F.MATRICULA,
                    F.SITUACAO,
                    F.DTADM,
                    F.DTDEM
                FROM TFPFUN F
                LEFT JOIN TFPFOL L ON F.CODEMP = L.CODEMP AND F.CODFUNC = L.CODFUNC
                WHERE F.CPF IN (
                    SELECT CPF 
                    FROM TFPFUN 
                    WHERE SITUACAO = 1
                    GROUP BY CPF 
                    HAVING COUNT(CPF) > 1
                )
                AND F.SITUACAO IN (1, 5, 6)
                AND L.CODFUNC IS NULL
            )

        UNION ALL

        SELECT
            21 AS ORDEM,
            'Vínculo Vazio' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TFPFUN 
            WHERE VINCULO IS NULL AND SITUACAO IN (1,5,6)

        UNION ALL

        SELECT
            22 AS ORDEM, 
            'Salário Base Vazio' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TFPFUN
            WHERE (SALBASE <= 0 OR REMUNBASE <= 0) AND SITUACAO IN (1,5,6)

        UNION ALL
            
            -- 23. SALARIO HISTORICO x SALARIO ATUAL
            SELECT 
                23 AS ORDEM,
                'Salário Historico X Salário Atual' AS TIPO,
                TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM (
                SELECT 
                    F.CODEMP, 
                    F.CODFUNC, 
                    F.NOMEFUNC, 
                    F.CPF,
                    F.SALBASE AS SALARIO_CADASTRO, 
                    B.SALBASE AS SALARIO_HISTORICO,
                    B.REFERENCIA AS ULTIMA_REF_HISTORICO,
                    (F.SALBASE - B.SALBASE) AS DIFERENCA
                FROM TFPFUN F
                INNER JOIN TFPBAS B ON F.CODEMP = B.CODEMP AND F.CODFUNC = B.CODFUNC
                WHERE B.REFERENCIA = (
                    SELECT MAX(REFERENCIA) 
                    FROM TFPBAS 
                    WHERE CODEMP = F.CODEMP AND CODFUNC = F.CODFUNC
                )
                AND F.SALBASE <> B.SALBASE AND F.SITUACAO IN (1,5,6)
            )        

        UNION ALL

        SELECT
            24 AS ORDEM,
            'Sem Linhas Na TFPFER' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TFPFUN F
            WHERE F.SITUACAO = 1
            AND F.VINCULO NOT IN (80,2,90)
            AND NOT EXISTS (
                SELECT 1
                FROM TFPFER E
                WHERE E.CODEMP = F.CODEMP
                AND E.CODFUNC = F.CODFUNC
                AND E.DTSAIDA IS NULL
            )

        UNION ALL

        SELECT
            25 AS ORDEM,
            'Período De Férias Negativo' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TFPFER 
            WHERE NUMDIASFER <= 0
  
        UNION ALL

        SELECT
            26 AS ORDEM,
            'Folha Eventos Que Indice Em Média Estão Como Decimal' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM (
                SELECT 
                    F.CODEMP, 
                    F.CODFUNC, 
                    F.TIPFOLHA,
                    F.REFERENCIA, 
                    F.CODEVENTO, 
                    E.DESCREVENTO,
                    E.INCSOBREMEDIAS,
                    F.SEQUENCIA, 
                    F.VLREVENTO, 
                    F.INDICE,
                    F.INDICE AS ORIGINAL_DECIMAL,
                    FLOOR(F.INDICE) + ((F.INDICE - FLOOR(F.INDICE)) * 0.60) AS SIMULACAO_SEXAGESIMAL
                FROM TFPFOL F
                INNER JOIN TFPEVE E ON F.CODEVENTO = E.CODEVENTO
                WHERE (F.INDICE - FLOOR(F.INDICE)) >= 0.60
                  AND E.INCSOBREMEDIAS = 'I'
            )

        UNION ALL

        SELECT
            27 AS ORDEM,
            'Acumulados Eventos Que Indice Em Média Estão Como Decimal' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM (
                SELECT 
                    A.CODEMP, 
                    A.CODFUNC, 
                    A.CODEVENTO, 
                    E.DESCREVENTO,
                    E.INCSOBREMEDIAS,
                    A.SEQUENCIA, 
                    A.ANO, 
                    A.INDJANEIRO, 
                    A.INDFEVEREIRO, 
                    A.INDMARCO, 
                    A.INDABRIL, 
                    A.INDMAIO, 
                    A.INDJUNHO, 
                    A.INDJULHO, 
                    A.INDAGOSTO, 
                    A.INDSETEMBRO, 
                    A.INDOUTUBRO, 
                    A.INDNOVEMBRO, 
                    A.INDDEZEMBRO
                FROM TFPACU A
                INNER JOIN TFPEVE E ON A.CODEVENTO = E.CODEVENTO
                WHERE E.INCSOBREMEDIAS = 'I'
                  AND (
                       (A.INDJANEIRO   - FLOOR(A.INDJANEIRO))   >= 0.60 OR
                       (A.INDFEVEREIRO - FLOOR(A.INDFEVEREIRO)) >= 0.60 OR
                       (A.INDMARCO     - FLOOR(A.INDMARCO))     >= 0.60 OR
                       (A.INDABRIL     - FLOOR(A.INDABRIL))     >= 0.60 OR
                       (A.INDMAIO      - FLOOR(A.INDMAIO))      >= 0.60 OR
                       (A.INDJUNHO     - FLOOR(A.INDJUNHO))     >= 0.60 OR
                       (A.INDJULHO     - FLOOR(A.INDJULHO))     >= 0.60 OR
                       (A.INDAGOSTO    - FLOOR(A.INDAGOSTO))    >= 0.60 OR
                       (A.INDSETEMBRO  - FLOOR(A.INDSETEMBRO))  >= 0.60 OR
                       (A.INDOUTUBRO   - FLOOR(A.INDOUTUBRO))   >= 0.60 OR
                       (A.INDNOVEMBRO  - FLOOR(A.INDNOVEMBRO))  >= 0.60 OR
                       (A.INDDEZEMBRO  - FLOOR(A.INDDEZEMBRO))  >= 0.60
                  )
            )

        UNION ALL

        SELECT
            28 AS ORDEM,
            'Ocorrências Sem Dt. Final Preenchida' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM (
                SELECT 
                    O.CODEMP,
                    O.CODFUNC,
                    O.NUOCOR,
                    O.CODHISTOCOR,
                    H.DESCRHISTOCOR,
                    O.DESCROCOR,
                    O.DTINICOCOR,
                    O.DTFINALOCOR
                FROM TFPOCO O
                INNER JOIN TFPHIS H ON O.CODHISTOCOR = H.CODHISTOCOR
                WHERE O.DTFINALOCOR IS NULL
            )

        UNION ALL

        SELECT
            29 AS ORDEM,
            'Funcionários Ativos Com S2299' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM (
                SELECT
                    C.SEQUENCIA,
                    F.CODEMP,
                    F.CODFUNC,
                    ROW_NUMBER() OVER(PARTITION BY F.CODEMP, F.CODFUNC ORDER BY C.SEQUENCIA DESC) AS RN
                FROM TTKESOCIALCONF C
                INNER JOIN TFPFUN F
                    ON C.CPF = F.CPF
                    AND C.MATRICULA = F.MATRICULAOLD
                WHERE C.EVENTO = 'S-2299'
                AND F.SITUACAO = 1
            )
        WHERE RN = 1

        UNION ALL

        SELECT
            30 AS ORDEM,
            'Período Aquisitivo De Férias Maior Que 30 Dias' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM (
                SELECT
                    FER.CODEMP,
                    FER.CODFUNC,
                    FER.DTINIAQUI,
                    FER.DTFINAQUI,
                    SUM(FER.NUMDIASFER) AS TOTAL_DIAS_FERIAS
                FROM TFPFER FER
                INNER JOIN TFPFUN FUN ON FUN.CODFUNC = FER.CODFUNC AND FUN.CODEMP = FER.CODEMP
                WHERE FUN.SITUACAO IN (1,5,6)
                GROUP BY
                    FER.CODEMP,
                    FER.CODFUNC,
                    FER.DTINIAQUI,
                    FER.DTFINAQUI,
                    FUN.SITUACAO
                HAVING SUM(FER.NUMDIASFER) > 30
            )

        UNION ALL

        SELECT
            31 AS ORDEM,
            'Carga Horária Vazia' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TFPFUN FUN
            INNER JOIN TFPFHO FHO ON FUN.CODEMP = FHO.CODEMP AND FUN.CODFUNC = FHO.CODFUNC
            WHERE FHO.DHALTER = (
                SELECT MAX(DHALTER)
                FROM TFPFHO
                WHERE CODEMP = FUN.CODEMP AND CODFUNC = FUN.CODFUNC
            )
            AND FUN.CODCARGAHOR IS NULL

        UNION ALL

        SELECT
            32 AS ORDEM,
            'Funcionário Sem Cargo/Função Preenchido' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TFPFUN
            WHERE SITUACAO = 1
            AND CODCARGO IS NULL
 
        UNION ALL

        SELECT
            33 AS ORDEM, 
            'Divergência Salário Cadastro X Histórico (HFU)' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM (
                SELECT
                    F.CODEMP,
                    F.CODFUNC,
                    H.REFERENCIA AS ULTIMA_REFERENCIA,
                    F.SALBASE AS SALARIO_CADASTRO,
                    H.SALBASE AS SALARIO_HISTORICO
                FROM TFPFUN F
                INNER JOIN TFPHFU H
                    ON F.CODEMP = H.CODEMP
                    AND F.CODFUNC = H.CODFUNC
                WHERE F.SITUACAO = 1
                AND H.REFERENCIA = (
                    SELECT MAX(REFERENCIA)
                    FROM TFPHFU H2
                    WHERE H2.CODEMP = F.CODEMP
                    AND H2.CODFUNC = F.CODFUNC
                )
                AND F.SALBASE <> H.SALBASE
            )

        UNION ALL

        SELECT
            35 AS ORDEM,
            'Vínculo Rubricas eSocial x Sankhya' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM (
                SELECT
                    T.CODEVENTO, T.CODRUBXML, T.DSCRUBRXML, T.IDETABRUBRXML, T.NROUNICO,
                    RUB.CODRUBR, RUB.IDETABRUBR, MAX(RUB.PERAPUR) AS PERAPUR,
                    T.NATRUBRXML, T.CODINCIRRFXML, T.CODINCFGTSXML, T.CODINCCPXML
                FROM TTKRELRUBAGT T
                INNER JOIN TFPEVE E ON T.CODEVENTO = E.CODEVENTO
                LEFT JOIN TTKRUBUSADAS RUB ON (RUB.CODRUBR = T.CODRUBXML AND RUB.IDETABRUBR = T.IDETABRUBRXML)
                WHERE RUB.PERAPUR >= TO_DATE('01/01/2024','DD/MM/YYYY')
                GROUP BY
                    T.CODEVENTO, E.DESCREVENTO, T.CODRUBXML, T.DSCRUBRXML, E.INCSOBREMEDIAS,
                    T.IDETABRUBRXML, T.NROUNICO, RUB.CODRUBR, RUB.IDETABRUBR,
                    T.NATRUBRXML, T.CODINCIRRFXML, T.CODINCFGTSXML, T.CODINCCPXML
            ) T235

        UNION ALL

        SELECT
            36 AS ORDEM, 
            'Cadastros' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM (
                SELECT 1 AS N FROM TSIEMP
                UNION ALL
                SELECT 1 FROM TFPFIS
                UNION ALL
                SELECT 1 FROM TFPREGCALC
                UNION ALL
                SELECT 1 FROM TFPSIN
                UNION ALL
                SELECT 1 FROM TFPCON
                UNION ALL
                SELECT 1 FROM TFPDEP
                UNION ALL
                SELECT 1 FROM TCBPLA
                UNION ALL
                SELECT 1 FROM TFPCTB
            ) T36

        UNION ALL

        SELECT
            37 AS ORDEM,
            'Config. Integração Financeira' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TFPFIN

        UNION ALL

        SELECT
            38 AS ORDEM,
            'Eventos Sankhya' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
            FROM TFPEVE EVE
            INNER JOIN TFPRUB RUB ON EVE.CODNATRUBRICA = RUB.CODNATRUBRICA

        <c:if test="${temTabelasCliente}">

        UNION ALL

        SELECT
            39 AS ORDEM,
            'Colaboradores Encontrados No eSocial Não Estão Na Planilha/Resumo' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
        FROM TFPFUN FUN
        WHERE (
                FUN.SITUACAO IN (1,5,6)
                AND NOT EXISTS (
                    SELECT 1
                    FROM AD_TTKFUNCLIENT T
                    WHERE T.CPF = FUN.CPF
                )
              )
           OR (
                FUN.SITUACAO = 0
                AND FUN.DTDEM = TO_DATE('31/01/2000','DD/MM/YYYY')
              )

        UNION ALL

        SELECT
            40 AS ORDEM,
            'Colaboradores Planilha/Resumo Que Não Foi Encontrado No eSocial' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
        FROM AD_TTKFUNCLIENT T
        WHERE NOT EXISTS (
            SELECT 1
            FROM TFPFUN FUN
            WHERE FUN.CPF = T.CPF
        )

        UNION ALL

        SELECT
            41 AS ORDEM,
            'Eventos Do Cliente' AS TIPO,
            TO_CHAR(COUNT(*), 'FM999G999G990') AS RESULTADO
        FROM AD_TTKEVTCLIENT

        </c:if>
        )
        SELECT 
            (200 + ORDEM) AS ID,
            TIPO,
            RESULTADO
        FROM ALL_SELECTS
        ORDER BY ORDEM
    </snk:query>

    <div class="container">
        <header class="dashboard-header">
            <h1><i class="fas fa-rocket"></i> Volumetria Deploy Agent - Folha</h1>
            <div class="header-controls">
                <a href="https://www.sankhya.com.br" target="_blank">
                    <img src="${BASE_FOLDER}img/logo_sankhya.svg" height="36" width="167"></img>
                </a>
            </div>
        </header>

        <main class="dashboard">
            <div class="card-grid">

                <c:forEach items="${contadores.rows}" var="row">
                    <div class="card" data-category="primary" onclick="javascript:abrirID_${row.ID}( ${CODUSU_LOG} )">
                        <div class="card-content">
                            <h3><c:out value="${row.TIPO}" /></h3>
                            <p><c:out value="${row.TIPO2}" /></p>
                        </div>
                        <div class="counter" data-count="1,247">
                            <span class="count-number"><c:out value="${row.RESULTADO}" /></span>
                            <span class="count-label">registros</span>
                        </div>
                    </div>
                </c:forEach>

            </div>
        </main>

    </div>

</body>
</html>