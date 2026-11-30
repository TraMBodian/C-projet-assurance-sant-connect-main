package com.assurance.sante.connect.entity;

import jakarta.persistence.AttributeConverter;
import jakarta.persistence.Converter;

/**
 * Convertit l'enum Java UserRole vers/depuis le type SQL user_role.
 * Mapping: CLIENT <-> ASSURE (les autres libellés sont identiques).
 */
@Converter
public class UserRoleConverter implements AttributeConverter<User.UserRole, String> {

    @Override
    public String convertToDatabaseColumn(User.UserRole attribute) {
        if (attribute == null) return null;
        return switch (attribute) {
            case CLIENT -> "ASSURE";
            default -> attribute.name();
        };
    }

    @Override
    public User.UserRole convertToEntityAttribute(String dbData) {
        if (dbData == null) return null;
        return switch (dbData) {
            case "ASSURE" -> User.UserRole.CLIENT;
            default -> User.UserRole.valueOf(dbData);
        };
    }
}