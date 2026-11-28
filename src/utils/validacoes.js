// =====================================================================
// conversoes de id usadas nas rotas - paulo
//
// quase toda rota fazia "Number(req.params.id)" e depois "Number.isInteger(id) || id <= 0"
// cada uma de um jeito (umas com < 0, outras com <= 0, outras sem conferir). agora é uma funcao so
// =====================================================================

// true se o valor é um id que pode existir no banco: numero inteiro de 1 pra cima
// aceita numero ou texto ("5" da true, "abc", "0", "-1" e "2.5" dao false)
function idValido(valor) {
    const numero = Number(valor);
    return Number.isInteger(numero) && numero >= 1;
}

// converte o id que veio da url ou do corpo: devolve o numero, ou null se nao for um id valido
// uso:  const id = lerId(req.params.id);
//       if (!id) return res.status(400).json({ erro: "ID inválido." });
function lerId(valor) {
    return idValido(valor) ? Number(valor) : null;
}

module.exports = { idValido, lerId };
