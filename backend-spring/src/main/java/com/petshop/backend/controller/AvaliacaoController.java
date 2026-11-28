package com.petshop.backend.controller;

import com.petshop.backend.model.Avaliacao;
import com.petshop.backend.repository.AvaliacaoRepository;
import jakarta.servlet.http.HttpSession;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;

import java.util.*;

@Controller
@CrossOrigin(origins = "*")
public class AvaliacaoController {

    private final AvaliacaoRepository avaliacaoRepository;
    private final com.petshop.backend.service.FilaService filaService;
    private final com.petshop.backend.repository.TutelaRepository tutelaRepository;

    public AvaliacaoController(AvaliacaoRepository avaliacaoRepository,
                               com.petshop.backend.service.FilaService filaService,
                               com.petshop.backend.repository.TutelaRepository tutelaRepository) {
        this.avaliacaoRepository = avaliacaoRepository;
        this.filaService = filaService;
        this.tutelaRepository = tutelaRepository;
    }

    // ==========================================================
    // ROTAS WEB (JSP)
    // ==========================================================

    @GetMapping("/avaliacoes")
    public String listarAvaliacoesWeb(HttpSession session, Model model) {
        if (session.getAttribute("adminLogado") == null) {
            return "redirect:/login";
        }
        List<com.petshop.backend.model.ItemFilaDTO> atendimentos = filaService.listarTodos();
        List<Map<String, Object>> avaliacoes = new ArrayList<>();
        for (Avaliacao avaliacao : avaliacaoRepository.findAll()) {
            Map<String, Object> linha = new HashMap<>();
            linha.put("idAval", avaliacao.getIdAval());
            linha.put("atendimentoId", avaliacao.getAtendimentoId());
            linha.put("nota", avaliacao.getNota());
            linha.put("comentario", avaliacao.getComentario());
            atendimentos.stream()
                    .filter(item -> Objects.equals(item.getId(), avaliacao.getAtendimentoId()))
                    .findFirst()
                    .ifPresent(item -> {
                        linha.put("nomePet", item.getNomePet());
                        linha.put("descricao", item.getServico());
                    });
            avaliacoes.add(linha);
        }
        model.addAttribute("avaliacoes", avaliacoes);
        return "avaliacoes";
    }

    @PostMapping("/admin/avaliacoes/excluir")
    public String excluirAvaliacaoWeb(@RequestParam("id") Integer id, HttpSession session) {
        if (session.getAttribute("adminLogado") == null) {
            return "redirect:/login";
        }
        avaliacaoRepository.deleteById(id);
        return "redirect:/avaliacoes";
    }

    // ==========================================================
    // APIS REST (CONSUMIDAS PELO FLUTTER)
    // ==========================================================

    @GetMapping("/api/avaliacoes/pendentes")
    @ResponseBody
    public ResponseEntity<List<Map<String, Object>>> listarPendentesApi(
            @RequestParam(value = "cpf") String cpf) {
        List<Map<String, Object>> resp = new ArrayList<>();
        String cpfLimpo = cpf == null ? "" : cpf.replaceAll("[^0-9]", "");
        if (cpfLimpo.isBlank()) return ResponseEntity.badRequest().body(resp);
        Set<Integer> petsDoTutor = new HashSet<>(tutelaRepository.findCodigoPetByCpf(cpfLimpo));

        for (com.petshop.backend.model.ItemFilaDTO item : filaService.listarTodos()) {
            if ("Concluído".equalsIgnoreCase(item.getStatus()) || "Concluido".equalsIgnoreCase(item.getStatus())) {
                // Só exibe serviços dos pets vinculados ao tutor autenticado.
                if (item.getIdPet() == null || !petsDoTutor.contains(item.getIdPet())) continue;

                boolean jaRespondida = avaliacaoRepository.findByAtendimentoId(item.getId()).isPresent();
                if (!jaRespondida) {
                    Map<String, Object> map = new HashMap<>();
                    map.put("id", item.getId());
                    map.put("nome_pet", item.getNomePet());
                    map.put("pet_id", item.getIdPet());
                    map.put("descricao", item.getServico());
                    resp.add(map);
                }
            }
        }

        return ResponseEntity.ok(resp);
    }

    @PostMapping("/api/avaliacoes")
    @ResponseBody
    public ResponseEntity<Map<String, Object>> salvarAvaliacaoApi(@RequestBody Map<String, Object> body) {
        Integer atendimentoId = body.get("servico_id") != null
                ? Integer.valueOf(body.get("servico_id").toString()) : null;
        Integer nota;
        try {
            nota = body.get("nota") != null ? Integer.valueOf(body.get("nota").toString()) : null;
        } catch (NumberFormatException e) {
            nota = null;
        }

        // RNF03 — a nota aceita exclusivamente 1, 2 ou 3
        if (nota == null || nota < 1 || nota > 3) {
            Map<String, Object> erro = new HashMap<>();
            erro.put("sucesso", false);
            erro.put("mensagem", "A nota deve ser 1, 2 ou 3.");
            return ResponseEntity.badRequest().body(erro);
        }

        boolean avaliacaoDeCompra = "Compra na Loja".equalsIgnoreCase(
                String.valueOf(body.getOrDefault("nome_pet", "")));
        if (avaliacaoDeCompra) {
            return ResponseEntity.status(409).body(Map.of(
                    "sucesso", false,
                    "mensagem", "O schema atual vincula avaliações a atendimentos, não a vendas."));
        }

        String cpf = body.get("cpf") == null ? "" : body.get("cpf").toString().replaceAll("[^0-9]", "");
        boolean atendimentoDoTutor = atendimentoId != null && !cpf.isBlank() && filaService.listarTodos().stream()
                .anyMatch(item -> Objects.equals(item.getId(), atendimentoId)
                        && item.getIdPet() != null
                        && tutelaRepository.findCodigoPetByCpf(cpf).contains(item.getIdPet()));
        if (!atendimentoDoTutor) {
            return ResponseEntity.status(404).body(Map.of(
                    "sucesso", false,
                    "mensagem", "Atendimento não encontrado para este tutor."));
        }

        String comentario = (String) body.getOrDefault("comentario", "");

        Optional<Avaliacao> opt = avaliacaoRepository.findByAtendimentoId(atendimentoId);
        Avaliacao aval = opt.orElseGet(Avaliacao::new);
        aval.setAtendimentoId(atendimentoId);
        aval.setNota(nota);
        aval.setComentario(comentario);

        avaliacaoRepository.save(aval);

        Map<String, Object> resp = new HashMap<>();
        resp.put("sucesso", true);
        resp.put("mensagem", "Avaliação enviada com sucesso!");
        return ResponseEntity.ok(resp);
    }
}
