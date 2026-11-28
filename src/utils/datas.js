// =====================================================================
// conversoes de data e hora usadas nas rotas - paulo
//
// antes cada arquivo de rota tinha o seu "const FUSO", a sua funcao "local" com o to_char
// e a sua regex de data. ficou tudo aqui pra nao repetir, igual o front faz com o utils/mascaras
// =====================================================================

// todas as datas e horas do sistema usam o horario de brasilia
// (o banco guarda em utc; o at time zone converte na ida e na volta)
const FUSO = "America/Sao_Paulo";

// pedaco de sql que formata uma data/hora do banco no horario de brasilia
//   dataLocal("b.start_datetime")       -> "2026-10-19T09:00"
//   dataLocal("h.changed_at", true)     -> "2026-10-19T09:00:00" (com segundos, usado no historico)
// os parenteses em volta da coluna garantem que uma conta tipo "inicio - 30 minutos"
// seja feita antes de converter o fuso
function dataLocal(coluna, comSegundos = false) {
    const formato = comSegundos ? 'YYYY-MM-DD"T"HH24:MI:SS' : 'YYYY-MM-DD"T"HH24:MI';
    return `to_char((${coluna}) AT TIME ZONE '${FUSO}', '${formato}')`;
}

// pedaco de sql pro caminho contrario: a hora que o usuario mandou ("2026-10-23T08:00")
// é de brasilia, entao avisa o banco disso antes de gravar
//   noFuso("$2") -> $2::timestamp AT TIME ZONE 'America/Sao_Paulo'
function noFuso(parametro) {
    return `${parametro}::timestamp AT TIME ZONE '${FUSO}'`;
}

// data no formato "AAAA-MM-DD" e que existe de verdade (2026-02-31 e 2026-13-45 nao passam)
// o javascript transforma 2026-02-31 em 03/03 sem reclamar, entao converte e volta pra texto:
// se mudou, é pq a data nao existe (antes isso chegava no banco e dava erro 500 nas reservas)
function dataValida(valor) {
    if (typeof valor !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(valor)) return false;
    const data = new Date(valor + "T00:00:00Z");
    return !isNaN(data) && data.toISOString().slice(0, 10) === valor;
}

// data e hora "2026-10-23T08:00" ou "2026-10-23 08:00" (data, T ou espaco, hora:minuto)
function dataHoraValida(valor) {
    return typeof valor === "string"
        && /^\d{4}-\d{2}-\d{2}[T ]([01]\d|2[0-3]):[0-5]\d$/.test(valor)
        && !isNaN(new Date(valor.replace(" ", "T")));
}

// as duas datas sao validas e o inicio vem antes do fim (usado nas reservas)
function periodoValido(inicio, fim) {
    const d1 = new Date(inicio);
    const d2 = new Date(fim);
    return !isNaN(d1.getTime()) && !isNaN(d2.getTime()) && d1 < d2;
}

module.exports = { FUSO, dataLocal, noFuso, dataValida, dataHoraValida, periodoValido };
