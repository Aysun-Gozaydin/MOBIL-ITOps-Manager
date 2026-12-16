package com.itops.manager.repository;

import com.itops.manager.entity.TicketComment;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;

/** ticket_comments tablosu için Spring Data JPA deposu. */
public interface TicketCommentRepository extends JpaRepository<TicketComment, Long> {

    Optional<TicketComment> findByCommentIdAndTicketId(Long commentId, Integer ticketId);

    /** Silinen satır sayısı. 0 = aynı anda gelen başka bir istek yorumu zaten silmiş. */
    @Modifying
    @Query("DELETE FROM TicketComment c WHERE c.commentId = :id")
    int deleteByCommentId(@Param("id") Long commentId);
}
