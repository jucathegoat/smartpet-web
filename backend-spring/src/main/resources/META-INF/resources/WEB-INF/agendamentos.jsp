<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib uri="jakarta.tags.core" prefix="c" %>
<!DOCTYPE html>
<html lang="pt-br">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Agendamentos - Smart Pet Admin</title>
    <link rel="stylesheet" href="/css/style.css">
    <style>
        .filtros { display:flex; gap:16px; align-items:end; flex-wrap:wrap; margin:18px 0; }
        .filtros label { display:block; margin-bottom:6px; }
        .filtros input, .filtros select { padding:8px; border:1px solid #ccc; border-radius:6px; }
        .badge { display:inline-block; padding:6px 10px; border-radius:6px; color:#fff; font-size:.82rem; font-weight:700; }
        .badge-agendado { background:#ceab37; }
        .badge-confirmado, .badge-concluido { background:#2e7d32; }
        .badge-cancelado { background:#c62828; }
        .badge-outro { background:#607d8b; }
        .sem-dados { text-align:center; padding:28px; color:#666; }
    </style>
</head>
<body>
    <header class="navbar">
        <div class="logo">🐾 Smart Pet Admin</div>
        <nav>
            <a href="/balconista">Balcão</a>
            <a href="/veterinario">Veterinário</a>
            <a href="/fila">Fila</a>
            <a href="/admin/agendamentos">Agendamentos</a>
            <a href="/pets">Pets</a>
            <a href="/clientes">Clientes</a>
            <a href="/loja">Loja</a>
            <a href="/vendas">Vendas</a>
            <a href="/caixa">Caixa</a>
            <a href="/avaliacoes">Avaliações</a>
            <a aria-hidden="true" tabindex="-1" style="visibility:hidden;pointer-events:none">Notificações</a>
            <a href="/logout" style="color:#ffcdd2">Sair</a>
        </nav>
    </header>
    <main class="container">
        <h2>📅 Agendamentos</h2>
        <p>Agendamentos com data e horário marcados pelo aplicativo.</p>

        <div class="filtros">
            <div>
                <label for="filtroData">Data</label>
                <input type="date" id="filtroData">
            </div>
            <div>
                <label for="filtroStatus">Status</label>
                <select id="filtroStatus">
                    <option value="">Todos</option>
                    <option value="Agendado">Agendado</option>
                    <option value="Confirmado">Confirmado</option>
                    <option value="Concluído">Concluído</option>
                    <option value="Cancelado">Cancelado</option>
                </select>
            </div>
        </div>

        <table class="tabela" id="tabelaAgendamentos">
            <thead>
                <tr>
                    <th>ID</th><th>Data</th><th>Hora</th><th>CPF</th><th>Pet</th>
                    <th>Serviço</th><th>Categoria</th><th>Status</th><th>Ações</th>
                </tr>
            </thead>
            <tbody>
                <c:forEach var="agenda" items="${agendamentos}">
                    <tr data-date="${agenda.data_agendamento}" data-status="${agenda.status}">
                        <td>#${agenda.id}</td>
                        <td>${agenda.data_formatada}</td>
                        <td>${agenda.hora_agendamento}</td>
                        <td>${agenda.cpf}</td>
                        <td><c:out value="${agenda.nomePet}" default="Pet não identificado" /></td>
                        <td><c:out value="${agenda.servico}" default="Serviço não informado" /></td>
                        <td><c:out value="${agenda.categoria}" default="Não informada" /></td>
                        <td>
                            <c:choose>
                                <c:when test="${agenda.status eq 'Agendado'}"><span class="badge badge-agendado">Agendado</span></c:when>
                                <c:when test="${agenda.status eq 'Confirmado'}"><span class="badge badge-confirmado">Confirmado</span></c:when>
                                <c:when test="${agenda.status eq 'Concluido' or agenda.status eq 'Concluído'}"><span class="badge badge-concluido">Concluído</span></c:when>
                                <c:when test="${agenda.status eq 'Cancelado'}"><span class="badge badge-cancelado">Cancelado</span></c:when>
                                <c:otherwise><span class="badge badge-outro"><c:out value="${agenda.status}" default="Não informado" /></span></c:otherwise>
                            </c:choose>
                        </td>
                        <td>
                            <c:if test="${agenda.status ne 'Concluido' and agenda.status ne 'Concluído' and agenda.status ne 'Cancelado'}">
                                <form action="/admin/agendamentos/${agenda.id}/concluir" method="post" style="margin:0">
                                    <button type="submit" class="btn btn-sucesso" onclick="return confirm('Marcar este agendamento como concluído?')">✓ Concluir</button>
                                </form>
                            </c:if>
                        </td>
                    </tr>
                </c:forEach>
                <c:if test="${empty agendamentos}">
                    <tr><td colspan="9" class="sem-dados">Nenhum agendamento encontrado.</td></tr>
                </c:if>
            </tbody>
        </table>
    </main>
    <script>
        const filtroData = document.getElementById('filtroData');
        const filtroStatus = document.getElementById('filtroStatus');
        const normalizar = valor => valor.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
        function filtrarAgendamentos() {
            const data = filtroData.value;
            const status = normalizar(filtroStatus.value);
            document.querySelectorAll('#tabelaAgendamentos tbody tr[data-date]').forEach(linha => {
                const dataOk = !data || linha.dataset.date === data;
                const statusOk = !status || normalizar(linha.dataset.status) === status;
                linha.hidden = !(dataOk && statusOk);
            });
        }
        filtroData.addEventListener('change', filtrarAgendamentos);
        filtroStatus.addEventListener('change', filtrarAgendamentos);
    </script>
</body>
</html>
