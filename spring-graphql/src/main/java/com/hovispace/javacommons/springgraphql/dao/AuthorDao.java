package com.hovispace.javacommons.springgraphql.dao;

import com.hovispace.javacommons.springgraphql.entity.Author;
import java.util.List;
import java.util.Optional;

public class AuthorDao {

    private final List<Author> _authors;

    public AuthorDao(List<Author> authors) {
        _authors = authors;
    }

    public Optional<Author> getAuthorById(String id) {
        return _authors.stream().filter(author -> id.equals(author.getId())).findFirst();
    }
}
