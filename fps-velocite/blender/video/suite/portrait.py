# l'adversaire en portrait, fond transparent
exec(open(__file__.replace('portrait.py', 'moteur.py')).read()); charger(S0+'/film2/vide.blend'); E0 = V((0, 0, 0)); ennemi(E0, (-3, -8, 0), ('Aiguille', 'Dragon', 'HookshotArmes'))
zone((-6, -9, 7), 900, 4, (1, .93, .88), E0); zone((7, 4, 5), 2600, 3, (1, .15, .25), E0); zone((-7, 6, 2), 2200, 3, (1, .2, .5), E0)
w = bpy.data.worlds.new('w'); w.use_nodes = True; sc.world = w; w.node_tree.nodes['Background'].inputs[0].default_value = (.2, .1, .2, 1)
cam = V((-1.6, -10.5, .2)); c.matrix_world = T(cam) @ (V((0, 0, .1))-cam).to_track_quat('-Z', 'Y').to_matrix().to_4x4(); c.data.lens = 34; sc.render.resolution_x = sc.render.resolution_y = 1000; sc.cycles.samples = 32; sc.render.filepath = S0+'/film2/ennemi.png'; bpy.ops.render.render(write_still=True)
