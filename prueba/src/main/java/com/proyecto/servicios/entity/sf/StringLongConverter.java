package com.proyecto.servicios.entity.sf;

import jakarta.persistence.AttributeConverter;
import jakarta.persistence.Converter;

@Converter
public class StringLongConverter implements AttributeConverter<String, Long> {
    @Override
    public Long convertToDatabaseColumn(String attribute) {
        if (attribute == null || attribute.isBlank()) {
            return null;
        }
        String digits = attribute.replaceAll("\\D", "");
        if (digits.isEmpty()) {
            return null;
        }
        return Long.parseLong(digits);
    }

    @Override
    public String convertToEntityAttribute(Long dbData) {
        return dbData == null ? null : String.valueOf(dbData);
    }
}
