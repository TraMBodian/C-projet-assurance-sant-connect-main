package com.assurance.sante.connect.repository;

import com.assurance.sante.connect.entity.ActiveSession;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;

public interface ActiveSessionRepository extends JpaRepository<ActiveSession, UUID> {

    List<ActiveSession> findByUserId(UUID userId);

    void deleteByUserId(UUID userId);
}