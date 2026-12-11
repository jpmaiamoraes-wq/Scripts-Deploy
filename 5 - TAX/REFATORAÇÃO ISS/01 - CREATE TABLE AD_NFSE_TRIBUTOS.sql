CREATE TABLE AD_NFSE_TRIBUTOS
(
    NUNOTA              NUMBER          NOT NULL,

    MODELO_NFSE         VARCHAR2(30),

    DATA_NFSE           VARCHAR2(100),
    NUMERO_NOTA         VARCHAR2(100),

    CNPJ_PRESTADOR      VARCHAR2(20),
    CNPJ_TOMADOR        VARCHAR2(20),

    CIDADE_PRESTACAO    VARCHAR2(100),
    COD_SERVICO         VARCHAR2(100),

    ISS_RETIDO          VARCHAR2(10),

    BASE_IMPOSTOS       NUMBER,
    BASE_IMPOSTOS_FEDERAIS NUMBER,
    ALIQ_ISS            NUMBER,
    VLR_ISS             NUMBER,

    ALIQ_PIS            NUMBER,
    ALIQ_COFINS         NUMBER,

    VLR_PIS             NUMBER,
    VLR_COFINS          NUMBER,
    VLR_CSLL            NUMBER,
    VLR_INSS            NUMBER,
    VLR_IRRF            NUMBER,

    VALOR_LIQUIDO       NUMBER,

    STATUS_EXTRACAO     VARCHAR2(30),
    ERRO_EXTRACAO       VARCHAR2(4000),

    DH_EXTRACAO         DATE DEFAULT SYSDATE,

    CONSTRAINT PK_AD_NFSE_TRIBUTOS
        PRIMARY KEY (NUNOTA)
);

------------------------------------------

CREATE INDEX IDX_AD_NFSE_TRIBUTOS_MODELO
    ON AD_NFSE_TRIBUTOS (MODELO_NFSE);

CREATE INDEX IDX_AD_NFSE_TRIBUTOS_STATUS
    ON AD_NFSE_TRIBUTOS (STATUS_EXTRACAO);

-------------------------------------------

INSERT INTO AD_NFSE_TRIBUTOS
(
    NUNOTA,
    MODELO_NFSE,
    DATA_NFSE,
    NUMERO_NOTA,
    CNPJ_PRESTADOR,
    CNPJ_TOMADOR,
    CIDADE_PRESTACAO,
    COD_SERVICO,
    ISS_RETIDO,
    BASE_IMPOSTOS,
    BASE_IMPOSTOS_FEDERAIS,
    ALIQ_ISS,
    VLR_ISS,
    ALIQ_PIS,
    ALIQ_COFINS,
    VLR_PIS,
    VLR_COFINS,
    VLR_CSLL,
    VLR_INSS,
    VLR_IRRF,
    VALOR_LIQUIDO,
    STATUS_EXTRACAO,
    ERRO_EXTRACAO,
    DH_EXTRACAO
)

WITH XML_BASE AS
(
    SELECT
        X.NUNOTA,
        XMLTYPE(X.XMLORIGINAL) AS DOC
    FROM TTKXMLNFSE X
    JOIN TGFCAB C ON C.NUNOTA = X.NUNOTA
    WHERE X.XMLORIGINAL IS NOT NULL
      AND NOT EXISTS
      (
          SELECT 1
          FROM AD_NFSE_TRIBUTOS R
          WHERE R.NUNOTA = X.NUNOTA
      )
),
CLASSIFICADO AS
(
    SELECT
        B.NUNOTA,
        B.DOC,
        CASE

            /* ==========================================
               NFSe PADRÃO NACIONAL
               ========================================== */
            WHEN XMLEXISTS(
                '//*[local-name()="NFSe"]
                   /*[local-name()="infNFSe"]
                   /*[local-name()="DPS"]'
                PASSING B.DOC
            )
            THEN 'NACIONAL'


            /* ==========================================
               ABRASF
               ========================================== */
            WHEN XMLEXISTS(
                '//*[local-name()="CompNfse"]
                   /*[local-name()="Nfse"]
                   /*[local-name()="InfNfse"]'
                PASSING B.DOC
            )
            THEN 'ABRASF'


            ELSE 'OUTRO'

        END AS MODELO_NFSE

    FROM XML_BASE B
)


/* ================================================================
   NFSe NACIONAL
   ================================================================ */

SELECT
    C.NUNOTA,
    'NACIONAL' AS MODELO_NFSE,
    XT.DATA_NFSE,
    XT.NUMERO_NOTA,
    XT.CNPJ_PRESTADOR,
    XT.CNPJ_TOMADOR,
    XT.CIDADE_PRESTACAO,
    XT.COD_SERVICO,
    XT.ISS_RETIDO,

    /* BASE */
    CASE
        WHEN REGEXP_LIKE(
                 REPLACE(XT.BASE_IMPOSTOS, ',', '.'),
                 '^-?[0-9]+([.][0-9]+)?$'
             )
        THEN TO_NUMBER(
                 REPLACE(XT.BASE_IMPOSTOS, ',', '.'),
                 '999999999999999D9999999999',
                 'NLS_NUMERIC_CHARACTERS=''.,'''
             )
    END AS BASE_IMPOSTOS,
    /* BASE DOS IMPOSTOS FEDERAIS */
    CASE
        WHEN REGEXP_LIKE(
                 REPLACE(XT.BASE_IMPOSTOS_FEDERAIS, ',', '.'),
                 '^-?[0-9]+([.][0-9]+)?$'
             )
        THEN TO_NUMBER(
                 REPLACE(XT.BASE_IMPOSTOS_FEDERAIS, ',', '.'),
                 '999999999999999D9999999999',
                 'NLS_NUMERIC_CHARACTERS=''.,'''
             )
    END AS BASE_IMPOSTOS_FEDERAIS,
    /* ALIQUOTA ISS */
    CASE
        WHEN REGEXP_LIKE(
                 REPLACE(XT.ALIQ_ISS, ',', '.'),
                 '^-?[0-9]+([.][0-9]+)?$'
             )
        THEN TO_NUMBER(
                 REPLACE(XT.ALIQ_ISS, ',', '.'),
                 '999999999999999D9999999999',
                 'NLS_NUMERIC_CHARACTERS=''.,'''
             )
    END AS ALIQ_ISS,
    /* VALOR ISS */
    CASE
        WHEN REGEXP_LIKE(
                 REPLACE(XT.VLR_ISS, ',', '.'),
                 '^-?[0-9]+([.][0-9]+)?$'
             )
        THEN TO_NUMBER(
                 REPLACE(XT.VLR_ISS, ',', '.'),
                 '999999999999999D9999999999',
                 'NLS_NUMERIC_CHARACTERS=''.,'''
             )
    END AS VLR_ISS,
    /* ALIQUOTA PIS */
    CASE
        WHEN REGEXP_LIKE(
                 REPLACE(XT.ALIQ_PIS, ',', '.'),
                 '^-?[0-9]+([.][0-9]+)?$'
             )
        THEN TO_NUMBER(
                 REPLACE(XT.ALIQ_PIS, ',', '.'),
                 '999999999999999D9999999999',
                 'NLS_NUMERIC_CHARACTERS=''.,'''
             )
    END AS ALIQ_PIS,
    /* ALIQUOTA COFINS */
    CASE
        WHEN REGEXP_LIKE(
                 REPLACE(XT.ALIQ_COFINS, ',', '.'),
                 '^-?[0-9]+([.][0-9]+)?$'
             )
        THEN TO_NUMBER(
                 REPLACE(XT.ALIQ_COFINS, ',', '.'),
                 '999999999999999D9999999999',
                 'NLS_NUMERIC_CHARACTERS=''.,'''
             )
    END AS ALIQ_COFINS,

    /* VALORES FEDERAIS */
    CASE
        WHEN REGEXP_LIKE(REPLACE(XT.VLR_PIS, ',', '.'), '^-?[0-9]+([.][0-9]+)?$')
        THEN TO_NUMBER(REPLACE(XT.VLR_PIS, ',', '.'), '999999999999999D9999999999',
                       'NLS_NUMERIC_CHARACTERS=''.,''')
    END,

    CASE
        WHEN REGEXP_LIKE(REPLACE(XT.VLR_COFINS, ',', '.'), '^-?[0-9]+([.][0-9]+)?$')
        THEN TO_NUMBER(REPLACE(XT.VLR_COFINS, ',', '.'), '999999999999999D9999999999',
                       'NLS_NUMERIC_CHARACTERS=''.,''')
    END,

    CASE
        WHEN REGEXP_LIKE(REPLACE(XT.VLR_CSLL, ',', '.'), '^-?[0-9]+([.][0-9]+)?$')
        THEN TO_NUMBER(REPLACE(XT.VLR_CSLL, ',', '.'), '999999999999999D9999999999',
                       'NLS_NUMERIC_CHARACTERS=''.,''')
    END,

    CASE
        WHEN REGEXP_LIKE(REPLACE(XT.VLR_INSS, ',', '.'), '^-?[0-9]+([.][0-9]+)?$')
        THEN TO_NUMBER(REPLACE(XT.VLR_INSS, ',', '.'), '999999999999999D9999999999',
                       'NLS_NUMERIC_CHARACTERS=''.,''')
    END,

    CASE
        WHEN REGEXP_LIKE(REPLACE(XT.VLR_IRRF, ',', '.'), '^-?[0-9]+([.][0-9]+)?$')
        THEN TO_NUMBER(REPLACE(XT.VLR_IRRF, ',', '.'), '999999999999999D9999999999',
                       'NLS_NUMERIC_CHARACTERS=''.,''')
    END,


    /* VALOR LIQUIDO */
    CASE
        WHEN REGEXP_LIKE(REPLACE(XT.VALOR_LIQUIDO, ',', '.'), '^-?[0-9]+([.][0-9]+)?$')
        THEN TO_NUMBER(REPLACE(XT.VALOR_LIQUIDO, ',', '.'), '999999999999999D9999999999',
                       'NLS_NUMERIC_CHARACTERS=''.,''')
    END,

    'PROCESSADO',
    NULL,
    SYSDATE

FROM CLASSIFICADO C

CROSS JOIN XMLTABLE
(
    '//*[local-name()="infNFSe"]'

    PASSING C.DOC

    COLUMNS

        DATA_NFSE VARCHAR2(100)
        PATH '
            *[local-name()="DPS"]
             /*[local-name()="infDPS"]
             /*[local-name()="dhEmi"]
        ',

        NUMERO_NOTA VARCHAR2(100)
        PATH '
            *[local-name()="nNFSe"]
        ',

        CNPJ_PRESTADOR VARCHAR2(20)
        PATH '
            *[local-name()="emit"]
             /*[local-name()="CNPJ" or local-name()="CPF"]
        ',

        CNPJ_TOMADOR VARCHAR2(20)
        PATH '
            *[local-name()="DPS"]
             /*[local-name()="infDPS"]
             /*[local-name()="toma"]
             /*[local-name()="CNPJ" or local-name()="CPF"]
        ',

        CIDADE_PRESTACAO VARCHAR2(100)
        PATH '
            *[local-name()="DPS"]
             /*[local-name()="infDPS"]
             /*[local-name()="serv"]
             //*[local-name()="cLocPrestacao"]
        ',

        COD_SERVICO VARCHAR2(100)
        PATH '
            *[local-name()="DPS"]
             /*[local-name()="infDPS"]
             /*[local-name()="serv"]
             /*[local-name()="cServ"]
             /*[local-name()="cTribNac"]
        ',

        ISS_RETIDO VARCHAR2(10)
        PATH '
            *[local-name()="DPS"]
             /*[local-name()="infDPS"]
             /*[local-name()="valores"]
             /*[local-name()="trib"]
             /*[local-name()="tribMun"]
             /*[local-name()="tpRetISSQN"]
        ',

        BASE_IMPOSTOS VARCHAR2(100)
        PATH '
             *[local-name()="valores"]
             /*[local-name()="vBC"]
        ',

        BASE_IMPOSTOS_FEDERAIS VARCHAR2(100)
        PATH '
            *[local-name()="DPS"]
             /*[local-name()="infDPS"]
             /*[local-name()="valores"]
             /*[local-name()="trib"]
             /*[local-name()="tribFed"]
             /*[local-name()="piscofins"]
             /*[local-name()="vBCPisCofins"]
        ',

        ALIQ_ISS VARCHAR2(100)
        PATH '
             *[local-name()="valores"]
             /*[local-name()="pAliqAplic"]
        ',

        VLR_ISS VARCHAR2(100)
        PATH '
             *[local-name()="valores"]
             /*[local-name()="vISSQN"]
        ',

        ALIQ_PIS VARCHAR2(100)
        PATH '
            *[local-name()="DPS"]
             /*[local-name()="infDPS"]
             /*[local-name()="valores"]
             /*[local-name()="trib"]
             /*[local-name()="tribFed"]
             /*[local-name()="piscofins"]
             /*[local-name()="pAliqPis"]
        ',

        ALIQ_COFINS VARCHAR2(100)
        PATH '
            *[local-name()="DPS"]
             /*[local-name()="infDPS"]
             /*[local-name()="valores"]
             /*[local-name()="trib"]
             /*[local-name()="tribFed"]
             /*[local-name()="piscofins"]
             /*[local-name()="pAliqCofins"]
        ',

        VLR_PIS VARCHAR2(100)
        PATH '
            *[local-name()="DPS"]
             /*[local-name()="infDPS"]
             /*[local-name()="valores"]
             /*[local-name()="trib"]
             /*[local-name()="tribFed"]
             /*[local-name()="piscofins"]
             /*[local-name()="vPis"]
        ',

        VLR_COFINS VARCHAR2(100)
        PATH '
            *[local-name()="DPS"]
             /*[local-name()="infDPS"]
             /*[local-name()="valores"]
             /*[local-name()="trib"]
             /*[local-name()="tribFed"]
             /*[local-name()="piscofins"]
             /*[local-name()="vCofins"]
        ',

        VLR_CSLL VARCHAR2(100)
        PATH '
            *[local-name()="DPS"]
             /*[local-name()="infDPS"]
             /*[local-name()="valores"]
             /*[local-name()="trib"]
             /*[local-name()="tribFed"]
             /*[local-name()="vRetCSLL"]
        ',

        VLR_INSS VARCHAR2(100)
        PATH '
            *[local-name()="DPS"]
             /*[local-name()="infDPS"]
             /*[local-name()="valores"]
             /*[local-name()="trib"]
             /*[local-name()="tribFed"]
             /*[local-name()="vRetCP"]
        ',

        VLR_IRRF VARCHAR2(100)
        PATH '
            *[local-name()="DPS"]
             /*[local-name()="infDPS"]
             /*[local-name()="valores"]
             /*[local-name()="trib"]
             /*[local-name()="tribFed"]
             /*[local-name()="vRetIRRF"]
        ',

        VALOR_LIQUIDO VARCHAR2(100)
        PATH '
            *[local-name()="valores"]
            /*[local-name()="vLiq"]
        '
) XT

WHERE C.MODELO_NFSE = 'NACIONAL'


UNION ALL


/* ================================================================
   ABRASF
   ================================================================ */

SELECT

    C.NUNOTA,
    'ABRASF',

    XT.DATA_NFSE,
    XT.NUMERO_NOTA,

    XT.CNPJ_PRESTADOR,
    XT.CNPJ_TOMADOR,

    XT.CIDADE_PRESTACAO,
    XT.COD_SERVICO,

    XT.ISS_RETIDO,

    TO_NUMBER(
        NULLIF(REPLACE(XT.BASE_IMPOSTOS, ',', '.'), ''),
        '999999999999999D9999999999',
        'NLS_NUMERIC_CHARACTERS=''.,'''
    ),

    TO_NUMBER(
        NULLIF(REPLACE(XT.BASE_IMPOSTOS_FEDERAIS, ',', '.'), ''),
        '999999999999999D9999999999',
        'NLS_NUMERIC_CHARACTERS=''.,'''
    ),

    TO_NUMBER(
        NULLIF(REPLACE(XT.ALIQ_ISS, ',', '.'), ''),
        '999999999999999D9999999999',
        'NLS_NUMERIC_CHARACTERS=''.,'''
    ),

    TO_NUMBER(
        NULLIF(REPLACE(XT.VLR_ISS, ',', '.'), ''),
        '999999999999999D9999999999',
        'NLS_NUMERIC_CHARACTERS=''.,'''
    ),

    NULL AS ALIQ_PIS,
    NULL AS ALIQ_COFINS,

    TO_NUMBER(
        NULLIF(REPLACE(XT.VLR_PIS, ',', '.'), ''),
        '999999999999999D9999999999',
        'NLS_NUMERIC_CHARACTERS=''.,'''
    ),

    TO_NUMBER(
        NULLIF(REPLACE(XT.VLR_COFINS, ',', '.'), ''),
        '999999999999999D9999999999',
        'NLS_NUMERIC_CHARACTERS=''.,'''
    ),

    TO_NUMBER(
        NULLIF(REPLACE(XT.VLR_CSLL, ',', '.'), ''),
        '999999999999999D9999999999',
        'NLS_NUMERIC_CHARACTERS=''.,'''
    ),

    TO_NUMBER(
        NULLIF(REPLACE(XT.VLR_INSS, ',', '.'), ''),
        '999999999999999D9999999999',
        'NLS_NUMERIC_CHARACTERS=''.,'''
    ),

    TO_NUMBER(
        NULLIF(REPLACE(XT.VLR_IRRF, ',', '.'), ''),
        '999999999999999D9999999999',
        'NLS_NUMERIC_CHARACTERS=''.,'''
    ),

    TO_NUMBER(
        NULLIF(REPLACE(XT.VALOR_LIQUIDO, ',', '.'), ''),
        '999999999999999D9999999999',
        'NLS_NUMERIC_CHARACTERS=''.,'''
    ),

    'PROCESSADO',
    NULL,
    SYSDATE

FROM CLASSIFICADO C

CROSS JOIN XMLTABLE
(
    '//*[local-name()="CompNfse"]
       /*[local-name()="Nfse"]
       /*[local-name()="InfNfse"]'

    PASSING C.DOC

    COLUMNS

        DATA_NFSE VARCHAR2(100)
            PATH '*[local-name()="DataEmissao"]',

        NUMERO_NOTA VARCHAR2(100)
            PATH '*[local-name()="Numero"]',

        CNPJ_PRESTADOR VARCHAR2(20)
            PATH '
                *[local-name()="PrestadorServico"]
                 //*[local-name()="Cnpj" or local-name()="Cpf"]
            ',

        CNPJ_TOMADOR VARCHAR2(20)
            PATH '
                *[local-name()="DeclaracaoPrestacaoServico"]
                /*[local-name()="InfDeclaracaoPrestacaoServico"]
                /*[local-name()="Tomador"]
                //*[local-name()="Cnpj" or local-name()="Cpf"]
            ',

        CIDADE_PRESTACAO VARCHAR2(100)
            PATH '
                *[local-name()="DeclaracaoPrestacaoServico"]
                /*[local-name()="InfDeclaracaoPrestacaoServico"]
                /*[local-name()="Servico"]
                /*[local-name()="CodigoMunicipio"]
            ',

        COD_SERVICO VARCHAR2(100)
            PATH '
                *[local-name()="DeclaracaoPrestacaoServico"]
                /*[local-name()="InfDeclaracaoPrestacaoServico"]
                /*[local-name()="Servico"]
                /*[local-name()="ItemListaServico"]
            ',

        ISS_RETIDO VARCHAR2(10)
            PATH '
                *[local-name()="DeclaracaoPrestacaoServico"]
                /*[local-name()="InfDeclaracaoPrestacaoServico"]
                /*[local-name()="Servico"]
                /*[local-name()="IssRetido"]
            ',

        BASE_IMPOSTOS VARCHAR2(100)
            PATH '
                *[local-name()="ValoresNfse"]
                 /*[local-name()="BaseCalculo"]
            ',
        
        BASE_IMPOSTOS_FEDERAIS VARCHAR2(100)
            PATH '
                *[local-name()="ValoresNfse"]
                 /*[local-name()="BaseCalculo"]
            ',

        ALIQ_ISS VARCHAR2(100)
            PATH '
                *[local-name()="ValoresNfse"]
                 /*[local-name()="Aliquota"]
            ',

        VLR_ISS VARCHAR2(100)
            PATH '
                *[local-name()="ValoresNfse"]
                 /*[local-name()="ValorIss"]
            ',

        VLR_PIS VARCHAR2(100)
            PATH '
                *[local-name()="DeclaracaoPrestacaoServico"]
                /*[local-name()="InfDeclaracaoPrestacaoServico"]
                /*[local-name()="Servico"]
                /*[local-name()="Valores"]
                /*[local-name()="ValorPis"]
            ',

        VLR_COFINS VARCHAR2(100)
            PATH '
                *[local-name()="DeclaracaoPrestacaoServico"]
                /*[local-name()="InfDeclaracaoPrestacaoServico"]
                /*[local-name()="Servico"]
                /*[local-name()="Valores"]
                /*[local-name()="ValorCofins"]
            ',

        VLR_CSLL VARCHAR2(100)
            PATH '
                *[local-name()="DeclaracaoPrestacaoServico"]
                /*[local-name()="InfDeclaracaoPrestacaoServico"]
                /*[local-name()="Servico"]
                /*[local-name()="Valores"]
                /*[local-name()="ValorCsll"]
            ',

        VLR_INSS VARCHAR2(100)
            PATH '
                *[local-name()="DeclaracaoPrestacaoServico"]
                /*[local-name()="InfDeclaracaoPrestacaoServico"]
                /*[local-name()="Servico"]
                /*[local-name()="Valores"]
                /*[local-name()="ValorInss"]
            ',

        VLR_IRRF VARCHAR2(100)
            PATH '
                *[local-name()="DeclaracaoPrestacaoServico"]
                /*[local-name()="InfDeclaracaoPrestacaoServico"]
                /*[local-name()="Servico"]
                /*[local-name()="Valores"]
                /*[local-name()="ValorIr"]
            ',

        VALOR_LIQUIDO VARCHAR2(100)
            PATH '
                *[local-name()="ValoresNfse"]
                 /*[local-name()="ValorLiquidoNfse"]
            '
) XT

WHERE C.MODELO_NFSE = 'ABRASF'


UNION ALL


/* ================================================================
   MODELO AINDA NÃO MAPEADO
   ================================================================ */

SELECT
    C.NUNOTA,
    'OUTRO',
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,

    'NAO_MAPEADO',

    'Modelo de XML ainda não contemplado pela rotina de extração.',

    SYSDATE

FROM CLASSIFICADO C

WHERE C.MODELO_NFSE = 'OUTRO';
