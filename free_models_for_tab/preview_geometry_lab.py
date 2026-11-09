"""FOR TAB: synthetic trajectory representation lab, no Roblox or upstream code.

Standard library only. No network, file writes, imports of game modules or game
parameters. Unitless fixtures are teaching data, never suggested SOP values.
Run after review: python3 preview_geometry_lab.py
"""
import json
import math
import random


def add(a, b):
    return tuple(x + y for x, y in zip(a, b))


def scale(a, k):
    return tuple(x * k for x in a)


def distance(a, b):
    return math.sqrt(sum((x - y) ** 2 for x, y in zip(a, b)))


def position(origin, velocity, acceleration, t):
    return add(add(origin, scale(velocity, t)), scale(acceleration, 0.5 * t * t))


def controls(origin, velocity, acceleration, duration):
    """Cubic controls for this constant-acceleration polynomial only."""
    end = position(origin, velocity, acceleration, duration)
    start_tangent = scale(velocity, duration / 3)
    end_velocity = add(velocity, scale(acceleration, duration))
    end_tangent = scale(end_velocity, duration / 3)
    return origin, add(origin, start_tangent), add(end, scale(end_tangent, -1)), end


def bezier(points, u):
    weights = ((1-u)**3, 3*(1-u)**2*u, 3*(1-u)*u*u, u**3)
    return tuple(sum(w * p[i] for w, p in zip(weights, points)) for i in range(3))


def euler(origin, velocity, acceleration, duration, steps, semi_implicit=False):
    dt = duration / steps
    p, v = origin, velocity
    for _ in range(steps):
        if semi_implicit:
            v = add(v, scale(acceleration, dt))
            p = add(p, scale(v, dt))
        else:
            p = add(p, scale(v, dt))
            v = add(v, scale(acceleration, dt))
    return p


def midpoint_chord_error(origin, velocity, acceleration, duration, segments):
    """Actual midpoint deviation for equal-time chords of this parabola.

    This is not a claim about the engine's internal segment parameterization.
    """
    dt = duration / segments
    errors = []
    for i in range(segments):
        left = position(origin, velocity, acceleration, i * dt)
        right = position(origin, velocity, acceleration, (i+1) * dt)
        chord_mid = scale(add(left, right), 0.5)
        curve_mid = position(origin, velocity, acceleration, (i+0.5) * dt)
        errors.append(distance(chord_mid, curve_mid))
    return max(errors)


def segment_hits_box(start, end, lower, upper):
    """Closed line segment against a closed axis-aligned box, synthetic math only."""
    enter, leave = 0.0, 1.0
    for origin, finish, low, high in zip(start, end, lower, upper):
        direction = finish - origin
        if direction == 0:
            if not low <= origin <= high:
                return False
            continue
        near, far = sorted(((low-origin)/direction, (high-origin)/direction))
        enter, leave = max(enter, near), min(leave, far)
        if enter > leave:
            return False
    return True


def synthetic_collision_counterexamples():
    """p(t)=(t,t*t), 0<=t<=1; point path, no engine, radius or arbitrary scene."""
    boxes = {
        'near_curve_midpoint': ((0.47, 0.22), (0.53, 0.28)),
        'near_single_chord_midpoint': ((0.47, 0.47), (0.53, 0.53)),
    }
    results = {}
    for name, (lower, upper) in boxes.items():
        # Both coordinates are monotone on this particular interval. Invert y=t*t
        # and intersect its time interval with the x interval and [0,1].
        low_t = max(0.0, lower[0], math.sqrt(max(0.0, lower[1])))
        high_t = min(1.0, upper[0], math.sqrt(upper[1]))
        analytic = low_t <= high_t
        chord_hits = {}
        for count in (1, 2, 4):
            chord_hits[str(count)] = any(segment_hits_box(
                (i/count, (i/count)**2), ((i+1)/count, ((i+1)/count)**2),
                lower, upper) for i in range(count))
        results[name] = {'lower': lower, 'upper': upper,
                         'analytic_point_path_hits': analytic,
                         'piecewise_chord_hits_by_count': chord_hits}
    assert results['near_curve_midpoint']['analytic_point_path_hits']
    assert not results['near_curve_midpoint']['piecewise_chord_hits_by_count']['1']
    assert results['near_curve_midpoint']['piecewise_chord_hits_by_count']['2']
    assert not results['near_single_chord_midpoint']['analytic_point_path_hits']
    assert results['near_single_chord_midpoint']['piecewise_chord_hits_by_count']['1']
    assert not results['near_single_chord_midpoint']['piecewise_chord_hits_by_count']['2']
    # Closed-boundary and parallel-axis sanity checks for this authored line helper.
    assert segment_hits_box((0, 0), (1, 0), (0.5, 0), (0.6, 0.1))
    assert not segment_hits_box((0, 0), (1, 0), (0.5, 0.1), (0.6, 0.2))
    return results


def main():
    rng = random.Random(20261108)
    max_error = 0.0
    cases = 24
    for _ in range(cases):
        o = tuple(rng.uniform(-4, 4) for _ in range(3))
        v = tuple(rng.uniform(-9, 9) for _ in range(3))
        a = tuple(rng.uniform(-6, 6) for _ in range(3))
        duration = rng.uniform(0.05, 3)
        c = controls(o, v, a, duration)
        for i in range(41):
            u = i / 40
            max_error = max(max_error, distance(bezier(c, u), position(o, v, a, duration*u)))
    assert max_error < 1e-10

    # Entirely synthetic, unitless, y-up. Not a source game's coordinate system.
    o, v, a, duration = (0., 0., 0.), (8., 12., 3.), (0., -10., 0.), 2.
    exact = position(o, v, a, duration)
    c = controls(o, v, a, duration)
    assert distance(c[0], o) == 0
    assert distance(c[-1], exact) == 0
    straight = controls(o, v, (0., 0., 0.), duration)
    assert distance(bezier(straight, 0.37), add(o, scale(v, duration*0.37))) < 1e-10
    assert all(math.isfinite(x) for p in controls(o, (0., 0., 0.), a, duration) for x in p)

    errors = {str(n): midpoint_chord_error(o, v, a, duration, n) for n in (4, 8, 16)}
    assert abs(errors['4'] / errors['8'] - 4) < 1e-10
    assert abs(errors['8'] / errors['16'] - 4) < 1e-10
    coarse = euler(o, v, a, duration, 4)
    fine = euler(o, v, a, duration, 16)
    semi = euler(o, v, a, duration, 4, True)
    assert distance(fine, exact) < distance(coarse, exact)
    assert coarse[1] > exact[1] > semi[1]
    shifted = position(o, v, a, duration + 0.1)
    assert distance(shifted, exact) > 0

    collision_examples = synthetic_collision_counterexamples()

    print(json.dumps({
        'scope': 'Original synthetic math checks only. No Roblox or source game executed.',
        'fixture': 'Unitless teaching data, not SOP parameters; main flight fixture is y-up, constant acceleration, no drag; separate point-curve/box collision counterexamples are analytic only.',
        'checks': {
            'cubic_matches_polynomial_samples': cases * 41,
            'maximum_sample_error': max_error,
            'endpoints': 'PASS', 'zero_acceleration_line': 'PASS',
            'zero_initial_velocity_finite_controls': 'PASS',
            'equal_time_chord_midpoint_error_quarters_when_segments_double': 'PASS',
            'Euler_smaller_steps_reduce_this_fixture_error': 'PASS',
            'Euler_order_changes_this_fixture_result': 'PASS',
            'time_origin_mismatch_changes_result': 'PASS',
            'single_chord_can_miss_real_curve_contact': 'PASS',
            'single_chord_can_invent_curve_contact': 'PASS',
            'two_chords_classify_these_two_boxes_correctly': 'PASS',
            'line_box_closed_boundary_and_parallel_checks': 'PASS'
        },
        'observations': {
            'analytic_endpoint': exact,
            'synthetic_point_curve_vs_chord_boxes': collision_examples,
            'explicit_Euler_4_steps': coarse,
            'semi_implicit_Euler_4_steps': semi,
            'explicit_Euler_16_steps': fine,
            'equal_time_chord_max_midpoint_deviation': errors,
            'point_at_time_2_1_instead_of_2': shifted,
            'time_mismatch_distance': distance(shifted, exact)
        },
        'does_not_prove': ['engine sampling equivalence', 'collision correctness',
            'visible width/depth/occlusion', 'moving-target prediction', 'current SOP correctness',
            'network fairness', 'performance', 'production suitability']
    }, indent=2))


if __name__ == '__main__':
    main()
