// =====================================================================
// validacao de cpf e cnpj pelos digitos verificadores (recebem so numeros) - paulo
//
// os 2 ultimos numeros de um cpf/cnpj nao sao aleatorios: eles sao calculados
// a partir dos outros numeros. se alguem digitar um numero errado, a conta nao
// bate e o documento e recusado. ex.: 529.982.247-25 e valido, 529.982.247-26 nao
// (isso nao confere se o cpf/cnpj existe na receita, so se ele e matematicamente valido.)
// =====================================================================

// calcula um digito verificador: multiplica cada numero pelo peso, soma e tira o resto de 11
// regra oficial: se o resto for 0 ou 1, o digito e 0; senao o digito e 11 - resto
function digito(numeros, pesos) {
    const soma = numeros.split("").reduce((total, n, i) => total + Number(n) * pesos[i], 0);
    const resto = soma % 11;
    return resto < 2 ? 0 : 11 - resto;
}

// cpf: 9 numeros + 2 digitos verificadores
function cpfValido(cpf) {
    // precisa ter 11 numeros e nao pode ser tudo igual (111.111.111-11 passaria na conta, mas e invalido)
    if (!/^\d{11}$/.test(cpf) || /^(\d)\1{10}$/.test(cpf)) return false;
    const d1 = digito(cpf.slice(0, 9), [10, 9, 8, 7, 6, 5, 4, 3, 2]);         // primeiro digito: usa os 9 primeiros numeros
    const d2 = digito(cpf.slice(0, 10), [11, 10, 9, 8, 7, 6, 5, 4, 3, 2]);    // segundo digito: usa os 9 + o primeiro digito
    return cpf === cpf.slice(0, 9) + d1 + d2;                                 // os digitos calculados batem com os digitados?
}

// cnpj: 12 numeros + 2 digitos verificadores (mesma ideia do cpf, so mudam os pesos)
function cnpjValido(cnpj) {
    // precisa ter 14 numeros e nao pode ser tudo igual (11.111.111/1111-11)
    if (!/^\d{14}$/.test(cnpj) || /^(\d)\1{13}$/.test(cnpj)) return false;
    const d1 = digito(cnpj.slice(0, 12), [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]);       // primeiro digito: usa os 12 primeiros
    const d2 = digito(cnpj.slice(0, 13), [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]);    // segundo digito: usa os 12 + o primeiro digito
    return cnpj === cnpj.slice(0, 12) + d1 + d2;
}

// deixa o e-mail minúsculo e sem espaços
function limparEmail(email) {
    return typeof email === "string" ? email.trim().toLowerCase() : email;
}

// tira tudo que nao for numero ("529.982.247-25" vira "52998224725")
function soNumeros(valor) {
    if (typeof valor === "number") valor = String(valor);
    return typeof valor === "string" ? valor.replace(/\D/g, "") : valor;
}

// devolve a mensagem de erro do cpf, ou null se estiver ok
function problemaCpf(cpf) {
    if (typeof cpf !== "string" || cpf.length === 0) return "informe o CPF";
    if (cpf.length !== 11) return `CPF inválido: deve ter 11 números`;
    // paulo: antes aceitava qualquer sequencia de 11 numeros (111.111.111-11 passava)
    // agora confere os digitos verificadores com a cpfValido ali de cima
    if (!cpfValido(cpf)) return "CPF inválido: confira os números (os dígitos verificadores não batem)";
    return null;
}

// telefone brasileiro com ddd: 10 numeros (fixo) ou 11 (celular)
function problemaTelefone(phone) {
    if (typeof phone !== "string" || phone.length === 0) return "informe o telefone";
    if (phone.length !== 10 && phone.length !== 11) return "telefone inválido: informe o DDD + número (10 ou 11 números)";
    return null;
}

module.exports = { cpfValido, cnpjValido, limparEmail, soNumeros, problemaCpf, problemaTelefone };
