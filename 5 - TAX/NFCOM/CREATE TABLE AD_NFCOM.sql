CREATE TABLE AD_NFCOM
AS
SELECT
    C.NUNOTA,
    I.SEQUENCIA,
    XT.NITEM,
    XT.CPROD,
    XT.XPROD,
    XT.CCLASS,
    XT.CFOP,
    XT.UMED,
    XT.QFATURADA,
    XT.VITEM,
    XT.VDESC,
    XT.VPROD,
    XT.CST_ICMS,
    XT.VBC_ICMS,
    XT.PICMS,
    XT.VICMS,
    XT.CST_PIS,
    XT.VBC_PIS,
    XT.PPIS,
    XT.VPIS,
    XT.CST_COFINS,
    XT.VBC_COFINS,
    XT.PCOFINS,
    XT.VCOFINS,
    XT.VBC_FUST,
    XT.PFUST,
    XT.VFUST,
    XT.VBC_FUNTTEL,
    XT.PFUNTTEL,
    XT.VFUNTTEL,
    XT.VRET_PIS,
    XT.VRET_COFINS,
    XT.VRET_CSLL,
    XT.VBC_IRRF,
    XT.VIRRF,
    XP.VPROD AS VPROD_TOTAL,
    XP.VNF

FROM TGFNFE N
JOIN TGFCAB C
    ON C.CHAVENFE = N.CHAVENFE
JOIN TGFITE I
    ON I.NUNOTA = C.NUNOTA,

XMLTABLE(
    XMLNAMESPACES(
        'http://www.portalfiscal.inf.br/nfcom' AS "ns"
    ),
    '/ns:nfcomProc/ns:NFCom/ns:infNFCom/ns:det'
    PASSING XMLTYPE(N.XML)
    COLUMNS
        NITEM       VARCHAR2(10)   PATH '@nItem',
        CPROD       VARCHAR2(100)  PATH 'ns:prod/ns:cProd',
        XPROD       VARCHAR2(4000) PATH 'ns:prod/ns:xProd',
        CCLASS      VARCHAR2(100)  PATH 'ns:prod/ns:cClass',
        CFOP        VARCHAR2(10)   PATH 'ns:prod/ns:CFOP',
        UMED        VARCHAR2(20)   PATH 'ns:prod/ns:uMed',
        QFATURADA   VARCHAR2(50)   PATH 'ns:prod/ns:qFaturada',
        VITEM       VARCHAR2(50)   PATH 'ns:prod/ns:vItem',
        VDESC       VARCHAR2(50)   PATH 'ns:prod/ns:vDesc',
        VPROD       VARCHAR2(50)   PATH 'ns:prod/ns:vProd',
        CST_ICMS    VARCHAR2(10)   PATH 'ns:imposto/*[1]/ns:CST',
        VBC_ICMS    VARCHAR2(50)   PATH 'ns:imposto/*[1]/ns:vBC',
        PICMS       VARCHAR2(50)   PATH 'ns:imposto/*[1]/ns:pICMS',
        VICMS       VARCHAR2(50)   PATH 'ns:imposto/*[1]/ns:vICMS',
        CST_PIS     VARCHAR2(10)   PATH 'ns:imposto/ns:PIS/ns:CST',
        VBC_PIS     VARCHAR2(50)   PATH 'ns:imposto/ns:PIS/ns:vBC',
        PPIS        VARCHAR2(50)   PATH 'ns:imposto/ns:PIS/ns:pPIS',
        VPIS        VARCHAR2(50)   PATH 'ns:imposto/ns:PIS/ns:vPIS',
        CST_COFINS  VARCHAR2(10)   PATH 'ns:imposto/ns:COFINS/ns:CST',
        VBC_COFINS  VARCHAR2(50)   PATH 'ns:imposto/ns:COFINS/ns:vBC',
        PCOFINS     VARCHAR2(50)   PATH 'ns:imposto/ns:COFINS/ns:pCOFINS',
        VCOFINS     VARCHAR2(50)   PATH 'ns:imposto/ns:COFINS/ns:vCOFINS',
        VBC_FUST    VARCHAR2(50)   PATH 'ns:imposto/ns:FUST/ns:vBC',
        PFUST       VARCHAR2(50)   PATH 'ns:imposto/ns:FUST/ns:pFUST',
        VFUST       VARCHAR2(50)   PATH 'ns:imposto/ns:FUST/ns:vFUST',
        VBC_FUNTTEL VARCHAR2(50)   PATH 'ns:imposto/ns:FUNTTEL/ns:vBC',
        PFUNTTEL    VARCHAR2(50)   PATH 'ns:imposto/ns:FUNTTEL/ns:pFUNTTEL',
        VFUNTTEL    VARCHAR2(50)   PATH 'ns:imposto/ns:FUNTTEL/ns:vFUNTTEL',
        VRET_PIS    VARCHAR2(50)   PATH 'ns:imposto/ns:retTrib/ns:vRetPIS',
        VRET_COFINS VARCHAR2(50)   PATH 'ns:imposto/ns:retTrib/ns:vRetCofins',
        VRET_CSLL   VARCHAR2(50)   PATH 'ns:imposto/ns:retTrib/ns:vRetCSLL',
        VBC_IRRF    VARCHAR2(50)   PATH 'ns:imposto/ns:retTrib/ns:vBCIRRF',
        VIRRF       VARCHAR2(50)   PATH 'ns:imposto/ns:retTrib/ns:vIRRF'
) XT,

XMLTABLE(
    XMLNAMESPACES(
        'http://www.portalfiscal.inf.br/nfcom' AS "ns"
    ),
    '/ns:nfcomProc/ns:NFCom/ns:infNFCom/ns:total'
    PASSING XMLTYPE(N.XML)
    COLUMNS
        VPROD VARCHAR2(50) PATH 'ns:vProd',
        VNF   VARCHAR2(50) PATH 'ns:vNF'
) XP

WHERE TO_NUMBER(I.SEQUENCIA) = TO_NUMBER(XT.NITEM)