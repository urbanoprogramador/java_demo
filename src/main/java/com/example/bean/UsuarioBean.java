package com.example.bean;

import com.example.dao.UsuarioDAO;
import com.example.model.Usuario;

import javax.faces.bean.ManagedBean;
import javax.faces.bean.RequestScoped;
import java.util.List;

@ManagedBean(name = "usuarioBean")
@RequestScoped
public class UsuarioBean {

    private Usuario usuario = new Usuario();
    private UsuarioDAO dao = new UsuarioDAO();

    public List<Usuario> getUsuarios() {
        return dao.findAll();
    }

    public String guardar() {
        dao.save(usuario);
        usuario = new Usuario();
        return "index.xhtml?faces-redirect=true";
    }

    // getters/setters
    public Usuario getUsuario() { return usuario; }
    public void setUsuario(Usuario usuario) { this.usuario = usuario; }
}