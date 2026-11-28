// src/middleware/token.js
// "Porteiros" da API. Rodam ANTES da rota e decidem se a requisição passa.
//   verificarToken  -> confere o JWT e descobre QUEM é (id + role)
//   exigirRole(...) -> confere se a role dessa pessoa pode usar a rota
const jwt = require("jsonwebtoken");
const { idValido } = require("../utils/validacoes"); // paulo: conferencia de id que antes era repetida aqui

// mesmos valores do enum user_role do banco
const ROLES = ["ADMIN", "CLIENT", "RECEPTION"];

function verificarToken(req, res, next) {
  // o front manda:  tokenorization: Bearer <token>
  const cabecalho =
    req.headers.authorization || req.headers.tokenorization || "";
  const token = cabecalho.startsWith("Bearer ") ? cabecalho.slice(7) : null;

  if (!token) {
    console.log(`[token] sem token em ${req.method} ${req.originalUrl}`);
    return res.status(401).json({ erro: "Token ausente. Faça login." });
  }

  try {
    // se a assinatura for inválida ou o token tiver vencido o verify lança erro
    const payload = jwt.verify(token, process.env.JWT_SECRET);

    // normaliza para maiúsculo (ADMIN / CLIENT / RECEPTION)
    const role = String(payload.role || "").toUpperCase();
    req.usuario = { id: payload.id, role };

    if (role === "ADMIN")
      console.log(
        `[token] ADMIN (id ${payload.id}) -> ${req.method} ${req.originalUrl}`,
      );
    else if (role === "RECEPTION")
      console.log(
        `[token] RECEPTION (id ${payload.id}) -> ${req.method} ${req.originalUrl}`,
      );
    else if (role === "CLIENT")
      console.log(
        `[token] CLIENT (id ${payload.id}) -> ${req.method} ${req.originalUrl}`,
      );
    else {
      console.log(`[token] role desconhecida "${payload.role}"`);
      return res.status(403).json({ erro: "Perfil de usuário inválido." });
    }

    next(); // passou segue para a próxima etapa
  } catch (err) {
    console.log(
      `[token] token inválido/expirado (${err.name}) em ${req.method} ${req.originalUrl}`,
    );
    return res
      .status(401)
      .json({ erro: "Token inválido ou expirado. Faça login novamente." });
  }
}

// uso: exigirRole('ADMIN')  ou  exigirRole('ADMIN', 'RECEPTION')
// precisa vir DEPOIS do verificarToken (é ele que preenche req.usuario)
function exigirRole(...permitidas) {
  return function (req, res, next) {
    const role = req.usuario && req.usuario.role;

    if (!permitidas.includes(role)) {
      console.log(
        `[ROLE] ${role} bloqueado em ${req.method} ${req.originalUrl} (precisa ser: ${permitidas.join(" ou ")})`,
      );
      return res.status(403).json({
        erro: `Acesso negado. Perfil necessário: ${permitidas.join(" ou ")}.`,
      });
    }

    console.log(`[ROLE] ${role} liberado em ${req.method} ${req.originalUrl}`);
    next();
  };
}

// atalho: qualquer um logado LÊ (GET), mas só ADMIN altera (POST/PUT/PATCH/DELETE)
function somenteAdminAltera(req, res, next) {
  if (req.method === "GET") return next();
  return exigirRole("ADMIN")(req, res, next);
}

// funcionário (RECEPTION) na gestão de usuários: vê todos, mas só cria/altera/remove CLIENT
async function recepcaoSoClientes(req, res, next) {
  if (req.usuario.role !== "RECEPTION" || req.method === "GET") return next();

  const negar = () =>
    res.status(403).json({ erro: "Funcionários só podem gerenciar contas de clientes." });

  if (req.body && req.body.role !== undefined && String(req.body.role).toUpperCase() !== "CLIENT") {
    return negar();
  }
  if (req.method === "POST") {
    req.body = { ...req.body, role: "CLIENT" };
    return next();
  }

  // PUT /clients/update/:id e DELETE /clients/delete/:id: o usuário alvo tem que ser CLIENT
  const id = Number(req.path.split("/").pop());
  if (!idValido(id)) return next();
  try {
    const { pool } = require("../config/db");
    const alvo = await pool.query("SELECT role FROM users WHERE id = $1", [id]);
    if (alvo.rowCount > 0 && alvo.rows[0].role !== "CLIENT") return negar();
    next();
  } catch (err) {
    next(err);
  }
}

// paulo: notificaçoes
// antes qualquer um logado via as notificaçoes de todo mundo (com nome, e-mail e mensagem)
// agora o cliente so ve as dele: GET /notificacoes/minhas ou /notificacoes/usuario/<o id dele>
// o resto (listar todas, criar aviso, editar, apagar) fica so pra recepçao e adm
function soAsMinhasNotificacoes(req, res, next) {
  const { id, role } = req.usuario;
  if (role === "ADMIN" || role === "RECEPTION") return next();
  if (req.method === "GET" && req.path === "/minhas") return next();
  const doUsuario = req.path.match(/^\/usuario\/(\d+)$/);
  if (req.method === "GET" && doUsuario && Number(doUsuario[1]) === Number(id)) return next();
  return res.status(403).json({ erro: "Você só pode ver as suas próprias notificações." });
}

// paulo: equipamentos da reserva
// o cliente so pode colocar, mudar ou tirar equipamento da reserva DELE
// pego o id da reserva do corpo (POST) ou do caminho (/reserva/15/equipamento/3) e confiro o dono no banco
// GET e as rotas de cadastro de equipamento (/equipamentos) passam direto, elas tem a regra delas no index.js
async function clienteSoNaPropriaReserva(req, res, next) {
  const { id, role } = req.usuario;
  if (role === "ADMIN" || role === "RECEPTION" || req.method === "GET") return next();
  if (req.path.startsWith("/equipamentos")) return next();

  const doCaminho = req.path.match(/^\/reserva\/(\d+)/);
  const bookingId = Number(doCaminho ? doCaminho[1] : req.body?.booking_id);
  if (!idValido(bookingId)) return next(); // a propria rota responde o 400

  try {
    const { pool } = require("../config/db");
    const dono = await pool.query("SELECT user_id FROM bookings WHERE id = $1", [bookingId]);
    if (dono.rowCount > 0 && Number(dono.rows[0].user_id) !== Number(id)) {
      return res.status(403).json({ erro: "Você só pode mexer nos equipamentos das suas próprias reservas." });
    }
    next();
  } catch (err) {
    next(err);
  }
}

module.exports = {
  verificarToken,
  exigirRole,
  somenteAdminAltera,
  recepcaoSoClientes,
  soAsMinhasNotificacoes,
  clienteSoNaPropriaReserva,
  ROLES,
};
