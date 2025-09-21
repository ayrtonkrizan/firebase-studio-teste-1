CREATE OR REPLACE VIEW `sysmass-d2a31.sysmass.online_sales`
AS
SELECT
    'Pagbank' as Nome,
    CAST(T.codigo_transacao as STRING) as Codigo,
    T.data_transacao as DataDaVenda,
    T.bandeira as Bandeira,
    T.forma_pagamento as FormaDePagamento,
    T.valor_bruto as ValorBruto,
    T.valor_liquido as ValorLiquido,
    T.valor_taxa as ValorTaxa,
    T.status as Status,
    T.identificacao_maquininha as Id,
    T.nome_cliente as Conta
FROM
  `sysmass-d2a31.sysmass.pagbank` T
  
UNION ALL 

SELECT
    'Pixmaq' as Nome,
    T.comprovante as Codigo,
    T.data_transacao as DataDaVenda,
    '' as Bandeira,
    '' as FormaDePagamento,
    T.valor as ValorBruto,
    T.valor as ValorLiquido,
    0 as ValorTaxa,
    '' as Status,
    T.serial as Id,
    '' as Conta,
FROM
  `sysmass-d2a31.sysmass.pixmaq` T

UNION ALL 

SELECT
    'Stone' as Nome,
    T.stone_id as Codigo,
    T.data_venda as DataDaVenda,
    T.bandeira as Bandeira,
    T.produto as FormaDePagamento,
    T.valor_bruto as ValorBruto,
    T.valor_liquido as ValorLiquido,
    T.desconto_mdr as ValorTaxa,
    T.ultimo_status as Status,
    T.n_serie as Id,
    '' as Conta
FROM
  `sysmass-d2a31.sysmass.stone` T
