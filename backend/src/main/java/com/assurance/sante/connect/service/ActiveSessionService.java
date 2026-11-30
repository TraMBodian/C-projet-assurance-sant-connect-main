package com.assurance.sante.connect.service;

import com.assurance.sante.connect.entity.ActiveSession;
import com.assurance.sante.connect.entity.User;
import com.assurance.sante.connect.repository.ActiveSessionRepository;
import com.assurance.sante.connect.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

@Service
@RequiredArgsConstructor
public class ActiveSessionService {

    private final ActiveSessionRepository repo;
    private final UserRepository userRepository;

    @Transactional
    public void login(User user) {
        // Ferme les sessions précédentes pour cet utilisateur
        repo.deleteByUserId(user.getId());
        ActiveSession session = ActiveSession.builder()
            .userId(user.getId())
            .lastActive(LocalDateTime.now())
            .createdAt(LocalDateTime.now())
            .build();
        repo.save(session);
    }

    public void updateActivity(String email) {
        userRepository.findByEmail(email).ifPresent(u ->
            repo.findByUserId(u.getId()).forEach(s -> {
                s.setLastActive(LocalDateTime.now());
                repo.save(s);
            })
        );
    }

    @Transactional
    public void logout(String email) {
        userRepository.findByEmail(email).ifPresent(u -> repo.deleteByUserId(u.getId()));
    }

    public List<ActiveSession> getActiveSessions() {
        return repo.findAll();
    }

    /** Supprime les sessions sans activité depuis plus de 15 minutes */
    @Scheduled(fixedRate = 60_000)
    public void cleanupInactiveSessions() {
        LocalDateTime cutoff = LocalDateTime.now().minusMinutes(15);
        repo.findAll().stream()
            .filter(s -> s.getLastActive() != null && s.getLastActive().isBefore(cutoff))
            .forEach(repo::delete);
    }

    /** Supprime définitivement les sessions inactives depuis plus de 24h */
    @Scheduled(cron = "0 0 2 * * ?")
    public void purgeOldSessions() {
        LocalDateTime cutoff = LocalDateTime.now().minusHours(24);
        repo.findAll().stream()
            .filter(s -> s.getLastActive() != null && s.getLastActive().isBefore(cutoff))
            .forEach(repo::delete);
    }
}