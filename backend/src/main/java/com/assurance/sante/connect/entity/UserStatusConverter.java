package com.assurance.sante.connect.entity;

import jakarta.persistence.AttributeConverter;
import jakarta.persistence.Converter;

/**
 * Convertit l'enum Java UserStatus vers/depuis le type SQL entity_status.
 * Mapping: ACTIVE<->ACTIF, PENDING<->EN_ATTENTE, REJECTED<->REJETE, SUSPENDED<->SUSPENDU.
 */
@Converter
public class UserStatusConverter implements AttributeConverter<User.UserStatus, String> {

    @Override
    public String convertToDatabaseColumn(User.UserStatus attribute) {
        if (attribute == null) return null;
        return switch (attribute) {
            case ACTIVE -> "ACTIF";
            case PENDING -> "EN_ATTENTE";
            case REJECTED -> "REJETE";
            case SUSPENDED -> "SUSPENDU";
        };
    }

    @Override
    public User.UserStatus convertToEntityAttribute(String dbData) {
        if (dbData == null) return null;
        return switch (dbData) {
            case "ACTIF" -> User.UserStatus.ACTIVE;
            case "EN_ATTENTE" -> User.UserStatus.PENDING;
            case "REJETE" -> User.UserStatus.REJECTED;
            case "SUSPENDU" -> User.UserStatus.SUSPENDED;
            default -> User.UserStatus.valueOf(dbData);
        };
    }
}